import 'package:drift/drift.dart';

enum BookFormat { epub, pdf, comic }

enum ReadingStatus {
  none('Sem status'),
  wantToRead('Quero ler'),
  reading('Lendo'),
  finished('Concluído');

  const ReadingStatus(this.label);
  final String label;
}

/// Dados do livro. Nunca são apagados: quando o arquivo some,
/// apenas [fileMissing] passa a ser verdadeiro.
@DataClassName('Book')
class Books extends Table {
  TextColumn get id => text()();

  /// SHA-256 do conteúdo, usado para não duplicar livros.
  TextColumn get fingerprint => text().unique()();
  TextColumn get title => text()();
  TextColumn get author => text()();
  TextColumn get format => textEnum<BookFormat>()();
  TextColumn get coverPath => text().nullable()();

  TextColumn get status => textEnum<ReadingStatus>()();
  IntColumn get rating => integer().nullable().customConstraint('CHECK (rating BETWEEN 1 AND 5)')();
  TextColumn get review => text().nullable()();
  DateTimeColumn get startedOn => dateTime().nullable()();
  DateTimeColumn get finishedOn => dateTime().nullable()();

  /// De 0 a 1.
  RealColumn get progress => real().withDefault(const Constant(0))();

  /// CFI no EPUB; número da página no PDF.
  TextColumn get position => text().nullable()();
  IntColumn get currentPage => integer().nullable()();
  IntColumn get pageCount => integer().nullable()();

  /// Índice de localizações do epub.js, para abrir mais rápido.
  TextColumn get epubLocations => text().nullable()();

  BoolColumn get fileMissing => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get lastOpenedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Arquivos do aparelho que correspondem a um livro (só dados locais).
@DataClassName('BookFile')
class BookFiles extends Table {
  TextColumn get uri => text()();
  TextColumn get bookId => text().references(Books, #id)();
  TextColumn get relativePath => text()();
  IntColumn get size => integer()();
  IntColumn get modifiedAt => integer()();

  /// Pasta da biblioteca (das Configurações) de onde o arquivo veio; nulo até a próxima varredura.
  TextColumn get folderUri => text().nullable()();

  @override
  Set<Column> get primaryKey => {uri};
}

@DataClassName('Bookmark')
class Bookmarks extends Table {
  TextColumn get id => text()();
  TextColumn get bookId => text().references(Books, #id)();
  TextColumn get position => text()();
  TextColumn get label => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {bookId, position},
  ];
}

@DataClassName('Highlight')
class Highlights extends Table {
  TextColumn get id => text()();
  TextColumn get bookId => text().references(Books, #id)();

  /// CFI do trecho no EPUB; "página:início:fim" no PDF.
  TextColumn get position => text()();
  TextColumn get snippet => text()();
  IntColumn get color => integer()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {bookId, position},
  ];
}

@DataClassName('ReadingSession')
class ReadingSessions extends Table {
  TextColumn get id => text()();
  TextColumn get bookId => text().references(Books, #id)();

  /// Dia local no formato AAAA-MM-DD.
  TextColumn get day => text()();
  DateTimeColumn get startedAt => dateTime()();
  IntColumn get seconds => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('Setting')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
