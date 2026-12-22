import 'dart:io';

import 'package:path/path.dart' as p;

import '../../data/database/database.dart';
import '../../data/repositories/file_repository.dart';
import 'manual_book.dart';
import 'storage_gateway.dart';

/// Os leitores precisam de um caminho local, então o livro é copiado para o
/// cache do app quando é aberto.
class BookFileStore {
  BookFileStore({required this.files, required this.storage, required this.cacheDir, this.featuredDir, this.manual});

  final FileRepository files;
  final StorageGateway storage;
  final Directory cacheDir;

  /// Manual embutido: abre direto do app, sem pasta do usuário.
  final ManualService? manual;

  /// Pasta das capas em alta da tela inicial.
  final Directory? featuredDir;

  final _opening = <String, Future<File?>>{};

  File _cached(Book book) => File(p.join(cacheDir.path, '${book.fingerprint}.${book.format.name}'));

  /// Apaga as cópias locais do livro (cache de leitura e capa). O arquivo
  /// original na pasta do usuário nunca é tocado.
  Future<void> discard(Book book) async {
    for (final path in [
      _cached(book).path,
      '${_cached(book).path}.part',
      ?book.coverPath,
      if (featuredDir != null) p.join(featuredDir!.path, '${book.id}.jpg'),
    ]) {
      try {
        final file = File(path);
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
  }

  /// Devolve null quando o arquivo original não existe mais ou não há acesso.
  Future<File?> open(Book book) {
    if (book.fingerprint == ManualBook.fingerprint && manual != null) return manual!.file();
    // O leitor e a capa em destaque podem abrir o mesmo livro juntos: os dois esperam a mesma cópia.
    // Callback em bloco: devolver o future de `remove` faria o future esperar por si mesmo.
    return _opening[book.id] ??= _open(book).whenComplete(() {
      _opening.remove(book.id);
    });
  }

  Future<File?> _open(Book book) async {
    final cached = _cached(book);
    final partial = File('${cached.path}.part');
    // Sem permissão ou com erro de leitura não se sabe se o original sumiu.
    var unreadable = false;
    for (final source in await files.ofBook(book.id)) {
      try {
        if (!await storage.exists(source.uri)) continue;
        if (await cached.exists() && await cached.length() == source.size) return cached;
        await cacheDir.create(recursive: true);
        await storage.copyToFile(source.uri, partial.path);
        return await partial.rename(cached.path);
      } catch (_) {
        unreadable = true;
        // Cópia interrompida (sem espaço, por exemplo) não fica ocupando o cache.
        try {
          if (await partial.exists()) await partial.delete();
        } catch (_) {}
      }
    }
    // Usa a cópia já feita, se houver, e não marca como apagado.
    if (unreadable) return await cached.exists() ? cached : null;
    if (await cached.exists()) await cached.delete();
    await files.remove([for (final file in await files.ofBook(book.id)) file.uri]);
    await files.refreshMissing();
    return null;
  }
}
