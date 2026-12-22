import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database/database.dart';

class BookRepository {
  BookRepository(this._db, {DateTime Function()? clock}) : _now = clock ?? DateTime.now;

  static const maxReviewLength = 500;

  final AppDatabase _db;
  final DateTime Function() _now;

  /// Todos os livros, sem o índice de localizações do EPUB (pesado e só o leitor usa; vem nulo aqui).
  Stream<List<Book>> watchAll() {
    final columns = [
      for (final c in _db.books.$columns)
        if (c != _db.books.epubLocations) c.name,
    ].join(', ');
    return _db
        .customSelect('SELECT $columns FROM books ORDER BY title', readsFrom: {_db.books})
        .watch()
        .map((rows) => [for (final row in rows) _db.books.map(row.data)]);
  }

  Stream<Book?> watch(String id) => (_db.select(_db.books)..where((b) => b.id.equals(id))).watchSingleOrNull();

  Future<List<Book>> all() => _db.select(_db.books).get();

  Future<Book?> find(String id) => (_db.select(_db.books)..where((b) => b.id.equals(id))).getSingleOrNull();

  Future<Book?> findByFingerprint(String fingerprint) =>
      (_db.select(_db.books)..where((b) => b.fingerprint.equals(fingerprint))).getSingleOrNull();

  Future<Book> create({
    required String fingerprint,
    required String title,
    required String author,
    required BookFormat format,
  }) async {
    final now = _now();
    final id = const Uuid().v4();
    await _db
        .into(_db.books)
        .insert(
          BooksCompanion.insert(
            id: id,
            fingerprint: fingerprint,
            title: title,
            author: author,
            format: format,
            status: ReadingStatus.none,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return (await find(id))!;
  }

  Future<void> _update(String id, BooksCompanion changes) =>
      (_db.update(_db.books)..where((b) => b.id.equals(id))).write(changes.copyWith(updatedAt: Value(_now())));

  /// Edição manual de título e autor; o scanner só mexe nisso se o arquivo mudar.
  Future<void> rename(String id, {required String title, required String author}) =>
      _update(id, BooksCompanion(title: Value(title), author: Value(author)));

  Future<void> setCover(String id, String path) => _update(id, BooksCompanion(coverPath: Value(path)));

  /// O conteúdo do arquivo mudou no mesmo lugar: mantém o histórico do livro.
  Future<void> replaceContent(
    String id, {
    required String fingerprint,
    required String title,
    required String author,
  }) => _update(
    id,
    BooksCompanion(
      fingerprint: Value(fingerprint),
      title: Value(title),
      author: Value(author),
      epubLocations: const Value(null),
    ),
  );

  /// Só as colunas de status: a linha inteira traz o índice do EPUB, e a posição é salva a cada página.
  Future<({ReadingStatus status, DateTime? startedOn})?> _statusOf(String id) {
    final query = _db.selectOnly(_db.books)
      ..addColumns([_db.books.status, _db.books.startedOn])
      ..where(_db.books.id.equals(id));
    return query
        .map((row) => (status: row.readWithConverter(_db.books.status)!, startedOn: row.read(_db.books.startedOn)))
        .getSingleOrNull();
  }

  /// Registra a abertura do livro; o primeiro acesso já o coloca como "Lendo".
  Future<void> markOpened(String id) async {
    final book = await _statusOf(id);
    if (book == null) return;
    final now = _now();
    final starting = book.status == ReadingStatus.none || book.status == ReadingStatus.wantToRead;
    await _update(
      id,
      BooksCompanion(
        lastOpenedAt: Value(now),
        status: starting ? const Value(ReadingStatus.reading) : const Value.absent(),
        startedOn: starting && book.startedOn == null ? Value(_dateOnly(now)) : const Value.absent(),
      ),
    );
  }

  Future<void> savePosition(
    String id, {
    required String position,
    double? progress,
    int? currentPage,
    int? pageCount,
  }) async {
    final book = await _statusOf(id);
    if (book == null) return;
    final value = progress?.clamp(0.0, 1.0);
    // Chegar ao fim conclui o livro que estava sendo lido.
    final finishing = value != null && value >= 0.995 && book.status == ReadingStatus.reading;
    await _update(
      id,
      BooksCompanion(
        position: Value(position),
        progress: value == null ? const Value.absent() : Value(value),
        currentPage: currentPage == null ? const Value.absent() : Value(currentPage),
        pageCount: pageCount == null ? const Value.absent() : Value(pageCount),
        status: finishing ? const Value(ReadingStatus.finished) : const Value.absent(),
        finishedOn: finishing ? Value(_dateOnly(_now())) : const Value.absent(),
      ),
    );
  }

  Future<void> saveEpubLocations(String id, String locations) =>
      _update(id, BooksCompanion(epubLocations: Value(locations)));

  /// Salva nota, resenha, status e datas escolhidos pela pessoa.
  Future<void> saveDetails(
    String id, {
    required ReadingStatus status,
    int? rating,
    String? review,
    DateTime? startedOn,
    DateTime? finishedOn,
  }) {
    if (rating != null && (rating < 1 || rating > 5)) {
      throw ArgumentError.value(rating, 'rating', 'A nota vai de 1 a 5');
    }
    final text = review?.trim();
    if (text != null && text.length > maxReviewLength) {
      throw ArgumentError.value(text.length, 'review', 'Resenha longa demais');
    }
    if (startedOn != null && finishedOn != null && finishedOn.isBefore(startedOn)) {
      throw ArgumentError('A data de fim é anterior à de início');
    }
    return _update(
      id,
      BooksCompanion(
        status: Value(status),
        rating: Value(rating),
        review: Value(text == null || text.isEmpty ? null : text),
        startedOn: Value(startedOn),
        finishedOn: Value(finishedOn),
      ),
    );
  }

  /// Zera tudo o que a leitura gerou (status, progresso, posição, datas, nota, resenha,
  /// marcadores, destaques e horas) e tira o livro de "Em leitura" e do histórico.
  /// O livro, o arquivo e a capa ficam como estão.
  Future<void> clearReadingData(String id) => _db.transaction(() async {
    await _deleteReadingRows(id);
    await _update(
      id,
      const BooksCompanion(
        status: Value(ReadingStatus.none),
        rating: Value(null),
        review: Value(null),
        startedOn: Value(null),
        finishedOn: Value(null),
        progress: Value(0),
        position: Value(null),
        currentPage: Value(null),
        lastOpenedAt: Value(null),
      ),
    );
  });

  Future<void> _deleteReadingRows(String bookId) async {
    await (_db.delete(_db.highlights)..where((t) => t.bookId.equals(bookId))).go();
    await (_db.delete(_db.bookmarks)..where((t) => t.bookId.equals(bookId))).go();
    await (_db.delete(_db.readingSessions)..where((t) => t.bookId.equals(bookId))).go();
  }

  static const _ignoredKey = 'ignoredBooks';

  /// Chave de um arquivo da pasta do usuário, para reconhecê-lo sem reler o conteúdo.
  static String fileKey(String uri, int size, int modifiedAt) => '$uri|$size|$modifiedAt';

  /// Livros excluídos pela pessoa: o scanner não os importa de novo.
  Future<({Set<String> fingerprints, Set<String> files})> ignored() async {
    final row = await (_db.select(_db.settings)..where((s) => s.key.equals(_ignoredKey))).getSingleOrNull();
    if (row == null) return (fingerprints: <String>{}, files: <String>{});
    final json = jsonDecode(row.value) as Map<String, dynamic>;
    return (
      fingerprints: {...(json['fingerprints'] as List).cast<String>()},
      files: {...(json['files'] as List).cast<String>()},
    );
  }

  Future<void> _saveIgnored(Set<String> fingerprints, Set<String> files) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: _ignoredKey,
          value: jsonEncode({'fingerprints': fingerprints.toList(), 'files': files.toList()}),
        ),
      );

  /// Marca um arquivo como ignorado (mesmo conteúdo achado em outro lugar).
  Future<void> ignoreFile(String key) => _db.transaction(() async {
    final current = await ignored();
    await _saveIgnored(current.fingerprints, {...current.files, key});
  });

  /// Apaga o livro e tudo que depende dele: arquivos conhecidos, marcadores,
  /// destaques e sessões de leitura, e passa a ignorá-lo nas próximas varreduras
  /// (o arquivo na pasta do usuário não é tocado). Devolve o livro apagado (ou null se não existia).
  Future<Book?> deleteWithData(String id) => _db.transaction(() async {
    final book = await find(id);
    if (book == null) return null;
    final current = await ignored();
    final owned = await (_db.select(_db.bookFiles)..where((t) => t.bookId.equals(id))).get();
    await _saveIgnored(
      {...current.fingerprints, book.fingerprint},
      {...current.files, for (final f in owned) fileKey(f.uri, f.size, f.modifiedAt)},
    );
    await _deleteReadingRows(id);
    await (_db.delete(_db.bookFiles)..where((t) => t.bookId.equals(id))).go();
    await (_db.delete(_db.books)..where((t) => t.id.equals(id))).go();
    return book;
  });

  static DateTime _dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);
}
