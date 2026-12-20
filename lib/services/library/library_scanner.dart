import 'dart:io';

import 'package:path/path.dart' as p;

import '../../data/database/database.dart';
import '../../data/repositories/book_repository.dart';
import '../../data/repositories/file_repository.dart';
import 'book_metadata.dart';
import 'cover_thumbnail.dart';
import 'storage_gateway.dart';

class ScanResult {
  int added = 0;
  int unchanged = 0;
  int updated = 0;
  int failed = 0;
  int missing = 0;

  /// Livros que a pessoa excluiu e que continuam na pasta.
  int ignored = 0;

  /// Falso quando alguma subpasta não pôde ser lida.
  bool complete = true;
}

class LibraryScanner {
  LibraryScanner({
    required this.books,
    required this.files,
    required this.storage,
    required this.coversDir,
    required this.tempDir,
    this.metadataReader = readMetadata,
    this.concurrency = 3,
  });

  final BookRepository books;
  final FileRepository files;
  final StorageGateway storage;
  final Directory coversDir;
  final Directory tempDir;
  final MetadataReader metadataReader;

  /// Quantos arquivos são importados ao mesmo tempo.
  final int concurrency;

  static BookFormat? formatOf(String name) => switch (p.extension(name).toLowerCase()) {
    '.epub' => BookFormat.epub,
    '.pdf' => BookFormat.pdf,
    '.cbz' || '.cbr' => BookFormat.comic,
    _ => null,
  };

  /// Varre todas as pastas juntas: um arquivo só some da lista se não estiver em nenhuma delas.
  /// Só os arquivos de dentro de cada pasta são lidos; pastas dentro dela são ignoradas.
  Future<ScanResult> scan(List<String> folderUris, {void Function(int done, int total)? onProgress}) async {
    final result = ScanResult();
    final found = <({StorageEntry entry, String path, String folder, BookFormat format})>[];

    Future<void> walk(String uri) async {
      for (final entry in await storage.list(uri)) {
        if (entry.isDir || entry.name.startsWith('.')) continue;
        if (formatOf(entry.name) case final format?) {
          found.add((entry: entry, path: entry.name, folder: uri, format: format));
        }
      }
    }

    // Pasta que falha deixa a varredura incompleta (nada é marcado como ausente);
    // se nenhuma pasta puder ser lida, a exceção sobe.
    Object? failure;
    var read = 0;
    for (final uri in folderUris) {
      try {
        await walk(uri);
        read++;
      } catch (error) {
        failure = error;
        result.complete = false;
      }
    }
    if (read == 0 && failure != null) throw failure;
    // Pastas que se sobrepõem (ex.: o aparelho inteiro e uma subpasta) listam o mesmo arquivo duas vezes.
    final unique = <String>{};
    found.retainWhere((f) => unique.add(f.entry.uri));

    final known = {for (final file in await files.all()) file.uri: file};
    final ignored = await books.ignored();

    // Vários arquivos ao mesmo tempo: enquanto um é copiado ou lido, outro é calculado.
    var next = 0, done = 0;
    Future<void> worker(int slot) async {
      while (next < found.length) {
        final (:entry, :path, :folder, :format) = found[next++];
        final previous = known[entry.uri];
        if (ignored.files.contains(BookRepository.fileKey(entry.uri, entry.size, entry.modifiedAt))) {
          result.ignored++;
        } else if (previous != null && previous.size == entry.size && previous.modifiedAt == entry.modifiedAt) {
          result.unchanged++;
          if (previous.folderUri != folder) await files.setFolder(entry.uri, folder);
        } else {
          try {
            await _import(entry, path, folder, format, previous, result, slot);
          } catch (_) {
            result.failed++;
          }
        }
        onProgress?.call(++done, found.length);
      }
    }

    onProgress?.call(0, found.length);
    await Future.wait([for (var slot = 0; slot < concurrency; slot++) worker(slot)]);

    if (result.complete) {
      final seen = found.map((f) => f.entry.uri).toSet();
      await files.remove(known.keys.where((uri) => !seen.contains(uri)));
    }
    result.missing = (await files.refreshMissing()).length;
    return result;
  }

  /// Só um livro é criado por vez: duas cópias do mesmo arquivo lidas juntas não geram dois livros.
  Future<void> _locked = Future.value();

  Future<T> _exclusive<T>(Future<T> Function() action) {
    final result = _locked.then((_) => action());
    _locked = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> _import(
    StorageEntry entry,
    String path,
    String folder,
    BookFormat format,
    BookFile? previous,
    ScanResult result,
    int slot,
  ) async {
    await tempDir.create(recursive: true);
    final temp = File(p.join(tempDir.path, 'import$slot.${format.name}'));
    try {
      await storage.copyToFile(entry.uri, temp.path);
      final fingerprint = await fingerprintOf(temp);
      if ((await books.ignored()).fingerprints.contains(fingerprint)) {
        await books.ignoreFile(BookRepository.fileKey(entry.uri, entry.size, entry.modifiedAt));
        result.ignored++;
        return;
      }

      // A leitura do arquivo (a parte lenta) fica fora da fila; só criar o livro é exclusivo.
      BookMetadata? metadata;
      if (await books.findByFingerprint(fingerprint) == null) {
        try {
          metadata = await metadataReader(temp, format);
        } catch (_) {
          metadata = const BookMetadata();
        }
      }

      var created = false;
      final book = await _exclusive(() async {
        final existing = await books.findByFingerprint(fingerprint);
        if (existing != null) {
          result.unchanged++;
          return existing;
        }
        final data = metadata ?? const BookMetadata();
        final title = data.title ?? p.basenameWithoutExtension(entry.name);
        final author = data.author ?? unknownAuthor;
        created = true;
        final replaced = previous != null && (await files.ofBook(previous.bookId)).length == 1;
        if (replaced) {
          await books.replaceContent(previous.bookId, fingerprint: fingerprint, title: title, author: author);
          result.updated++;
          return (await books.find(previous.bookId))!;
        }
        result.added++;
        return books.create(fingerprint: fingerprint, title: title, author: author, format: format);
      });

      if (created && metadata?.cover != null) {
        await coversDir.create(recursive: true);
        final cover = metadata!.cover!;
        final small = await shrinkCover(cover);
        final extension = identical(small, cover) ? metadata.coverExtension : 'jpg';
        final file = File(p.join(coversDir.path, '${book.id}.$extension'));
        await file.writeAsBytes(small);
        await books.setCover(book.id, file.path);
      }

      await files.save(
        uri: entry.uri,
        bookId: book.id,
        relativePath: path,
        size: entry.size,
        modifiedAt: entry.modifiedAt,
        folderUri: folder,
      );
      await files.markPresent(book.id);
    } finally {
      if (await temp.exists()) await temp.delete();
    }
  }
}
