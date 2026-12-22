import 'package:drift/drift.dart';

import '../database/database.dart';

class ReadingRepository {
  ReadingRepository(this._db);

  final AppDatabase _db;

  Stream<List<ReadingSession>> watchSessions() => _db.select(_db.readingSessions).watch();

  Future<List<ReadingSession>> sessions() => _db.select(_db.readingSessions).get();

  /// Total lido no dia [day] (AAAA-MM-DD), somado no banco.
  Future<int> secondsOn(String day) => _totalWhere(_db.readingSessions.day.equals(day));

  /// Total lido no livro [bookId], somado no banco.
  Future<int> secondsOfBook(String bookId) => _totalWhere(_db.readingSessions.bookId.equals(bookId));

  Future<int> _totalWhere(Expression<bool> filter) async {
    final total = _db.readingSessions.seconds.sum();
    final query = _db.selectOnly(_db.readingSessions)
      ..addColumns([total])
      ..where(filter);
    return (await query.getSingle()).read(total) ?? 0;
  }

  /// Soma [seconds] à sessão [id], criando-a se ainda não existir.
  Future<void> addTime({
    required String id,
    required String bookId,
    required String day,
    required DateTime startedAt,
    required int seconds,
  }) => _db.transaction(() async {
    // O livro pode ter sido excluído pela tela de detalhes com o leitor ainda aberto por baixo.
    final book = _db.selectOnly(_db.books)
      ..addColumns([_db.books.id])
      ..where(_db.books.id.equals(bookId));
    if (await book.getSingleOrNull() == null) return;
    await _db
        .into(_db.readingSessions)
        .insert(
          ReadingSessionsCompanion.insert(id: id, bookId: bookId, day: day, startedAt: startedAt, seconds: seconds),
          onConflict: DoUpdate((old) => ReadingSessionsCompanion.custom(seconds: old.seconds + Constant(seconds))),
        );
  });
}
