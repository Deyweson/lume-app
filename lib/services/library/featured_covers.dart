import 'dart:io';

import 'package:path/path.dart' as p;

import '../../data/database/database.dart';
import 'book_file_store.dart';
import 'book_metadata.dart';
import 'cover_thumbnail.dart';

/// Capa em alta qualidade só para o livro em destaque na tela inicial. A estante continua com as
/// capas pequenas; esta é refeita a partir do próprio livro, uma vez, e guardada à parte.
class FeaturedCovers {
  FeaturedCovers(this._files, this.dir);

  final BookFileStore _files;
  final Directory dir;

  final _running = <String, Future<String?>>{};

  File _fileOf(Book book) => File(p.join(dir.path, '${book.id}.jpg'));

  /// Caminho da capa em alta, gerando-a se ainda não existe. Null se não foi possível
  /// (o app então usa a capa pequena).
  Future<String?> ensure(Book book) {
    if (book.coverPath == null) return Future.value(null);
    // Callback em bloco: devolver o future de `remove` faria o future esperar por si mesmo.
    return _running[book.id] ??= _build(book).whenComplete(() {
      _running.remove(book.id);
    });
  }

  Future<String?> _build(Book book) async {
    final target = _fileOf(book);
    try {
      // A capa pequena mais nova que a em alta indica que o arquivo do livro mudou.
      if (await target.exists() && !(await File(book.coverPath!).lastModified()).isAfter(await target.lastModified())) {
        return target.path;
      }
      final source = await _files.open(book);
      if (source == null) return null;
      final cover = book.format == BookFormat.pdf
          ? await renderPdfCover(source.path, width: featuredCoverWidth.toDouble())
          : (await readMetadata(source, book.format)).cover;
      if (cover == null) return null;
      final big = await shrinkCover(cover, width: featuredCoverWidth, quality: 90);
      await dir.create(recursive: true);
      final partial = File('${target.path}.part');
      await partial.writeAsBytes(big);
      await partial.rename(target.path);
      return target.path;
    } catch (_) {
      return null;
    }
  }
}
