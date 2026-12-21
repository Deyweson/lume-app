import 'package:drift/drift.dart';

import '../../services/library/manual_book.dart';
import '../database/database.dart';

/// Arquivos locais. Fica separado dos demais porque nunca será compartilhado.
class FileRepository {
  FileRepository(this._db);

  final AppDatabase _db;

  Future<List<BookFile>> all() => _db.select(_db.bookFiles).get();

  Stream<List<BookFile>> watchAll() => _db.select(_db.bookFiles).watch();

  Future<List<BookFile>> ofBook(String bookId) =>
      (_db.select(_db.bookFiles)..where((f) => f.bookId.equals(bookId))).get();

  Future<void> save({
    required String uri,
    required String bookId,
    required String relativePath,
    required int size,
    required int modifiedAt,
    String? folderUri,
  }) => _db
      .into(_db.bookFiles)
      .insertOnConflictUpdate(
        BookFilesCompanion.insert(
          uri: uri,
          bookId: bookId,
          relativePath: relativePath,
          size: size,
          modifiedAt: modifiedAt,
          folderUri: Value(folderUri),
        ),
      );

  Future<void> setFolder(String uri, String folderUri) => (_db.update(
    _db.bookFiles,
  )..where((f) => f.uri.equals(uri))).write(BookFilesCompanion(folderUri: Value(folderUri)));

  /// Tira o livro de "removido" assim que um arquivo dele é encontrado, sem esperar o fim da varredura.
  Future<void> markPresent(String bookId) =>
      (_db.update(_db.books)..where((b) => b.id.equals(bookId) & b.fileMissing.equals(true))).write(
        const BooksCompanion(fileMissing: Value(false)),
      );

  Future<void> remove(Iterable<String> uris) => (_db.delete(_db.bookFiles)..where((f) => f.uri.isIn(uris))).go();

  /// Marca como ausentes os livros sem nenhum arquivo, e o contrário (o manual embutido nunca fica ausente).
  /// Devolve os ids dos livros ausentes.
  Future<List<String>> refreshMissing() => _db.transaction(() async {
    final present = (await all()).map((f) => f.bookId).toSet();
    await (_db.update(
      _db.books,
    )..where((b) => b.id.isIn(present))).write(const BooksCompanion(fileMissing: Value(false)));
    await (_db.update(_db.books)
          ..where((b) => b.id.isNotIn(present) & b.fingerprint.equals(ManualBook.fingerprint).not()))
        .write(const BooksCompanion(fileMissing: Value(true)));
    final missing = await (_db.select(_db.books)..where((b) => b.fileMissing.equals(true))).get();
    return [for (final book in missing) book.id];
  });
}
