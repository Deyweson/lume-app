import 'package:drift/drift.dart';

import '../database/database.dart';

class ReadingRepository {
  ReadingRepository(this._db);

  final AppDatabase _db;

  Stream<List<ReadingSession>> watchSessions() => _db.select(_db.readingSessions).watch();

  Future<List<ReadingSession>> sessions() => _db.select(_db.readingSessions).get();

  /// Soma [seconds] à sessão [id], criando-a se ainda não existir.
  Future<void> addTime({
    required String id,
    required String bookId,
    required String day,
    required DateTime startedAt,
    required int seconds,
  }) => _db
      .into(_db.readingSessions)
      .insert(
        ReadingSessionsCompanion.insert(id: id, bookId: bookId, day: day, startedAt: startedAt, seconds: seconds),
        onConflict: DoUpdate((old) => ReadingSessionsCompanion.custom(seconds: old.seconds + Constant(seconds))),
      );
}
