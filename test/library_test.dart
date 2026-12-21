import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_app/data/database/database.dart';
import 'package:livro_app/data/repositories/book_repository.dart';
import 'package:livro_app/data/repositories/file_repository.dart';
import 'package:livro_app/data/repositories/reading_repository.dart';
import 'package:livro_app/services/library/book_file_store.dart';
import 'package:livro_app/services/library/book_metadata.dart';
import 'package:livro_app/services/library/library_scanner.dart';
import 'package:livro_app/services/library/storage_gateway.dart';

import 'support/fake_storage.dart';
import 'support/fixtures.dart';

void main() {
  watchAllTests();
  late AppDatabase db;
  late BookRepository books;
  late FileRepository files;
  late FakeStorage storage;
  late Directory dir;
  late LibraryScanner scanner;
  // Duas pastas da biblioteca: a raiz e "classicos". O que está dentro de "classicos/sub" não é lido.
  const folders = ['', 'classicos'];

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    books = BookRepository(db);
    files = FileRepository(db);
    storage = FakeStorage()
      ..put('dom.epub', buildEpub())
      ..put('classicos/grande.pdf', buildPdf())
      ..put('classicos/sub/escondido.epub', buildEpub())
      ..put('leia-me.txt', buildPdf());
    dir = Directory.systemTemp.createTempSync('lume');
    scanner = LibraryScanner(
      books: books,
      files: files,
      storage: storage,
      coversDir: Directory('${dir.path}/covers'),
      tempDir: Directory('${dir.path}/tmp'),
      // O PDFium não roda nos testes de unidade.
      metadataReader: (file, format) async {
        if (format == BookFormat.epub) return readMetadata(file, format);
        final info = readPdfInfo(file.readAsBytesSync());
        return BookMetadata(title: info.title, author: info.author);
      },
    );
  });

  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  Future<Book> bookTitled(String title) async => (await books.all()).singleWhere((b) => b.title == title);

  test('limpar dados de leitura tira o livro de "Em leitura" e mantém o livro', () async {
    await scanner.scan(folders);
    final book = await bookTitled('Dom Casmurro');
    final reading = ReadingRepository(db);
    await books.markOpened(book.id);
    await books.savePosition(book.id, position: '12', progress: 0.4, currentPage: 12, pageCount: 30);
    await reading.addTime(
      id: 's1',
      bookId: book.id,
      day: '2026-12-21',
      startedAt: DateTime(2026, 12, 21),
      seconds: 300,
    );
    expect((await books.find(book.id))!.status, ReadingStatus.reading);

    await books.clearReadingData(book.id);

    final cleared = (await books.find(book.id))!;
    expect(cleared.status, ReadingStatus.none);
    expect(cleared.progress, 0);
    expect(cleared.position, isNull);
    expect(cleared.lastOpenedAt, isNull);
    expect(cleared.startedOn, isNull);
    expect(await reading.sessions(), isEmpty);
    expect(cleared.title, 'Dom Casmurro');
  });

  test('importa EPUB e PDF das pastas escolhidas, com título, autor e capa', () async {
    final result = await scanner.scan(folders);
    expect(result.added, 2);
    final epub = await bookTitled('Dom Casmurro');
    expect(epub.author, 'Machado de Assis');
    expect(File(epub.coverPath!).existsSync(), isTrue);
    expect((await bookTitled('Grande Sertao')).author, 'Guimaraes Rosa');
  });

  test('não lê pastas dentro das pastas escolhidas e guarda a pasta de cada livro', () async {
    await scanner.scan(folders);
    final all = await books.all();
    expect(all.map((b) => b.title), isNot(contains('Escondido')));
    expect(all.length, 2);
    final byUri = {for (final f in await files.all()) f.uri: f.folderUri};
    expect(byUri, {'dom.epub': '', 'classicos/grande.pdf': 'classicos'});
  });

  test('livro de subpasta de uma varredura antiga some da estante ao varrer sem recursão', () async {
    final sub = FakeStorage()..put('sub/velho.epub', buildEpub());
    final old = LibraryScanner(
      books: books,
      files: files,
      storage: sub,
      coversDir: Directory('${dir.path}/covers'),
      tempDir: Directory('${dir.path}/tmp'),
    );
    await old.scan(['sub']);
    expect((await books.all()).single.fileMissing, isFalse);
    await old.scan(['']);
    expect((await books.all()).single.fileMissing, isTrue);
  });

  test('livro removido volta para a estante assim que é encontrado, antes de a varredura acabar', () async {
    await scanner.scan(folders);
    final saved = Map.of(storage.files);
    storage.files.clear();
    await scanner.scan(folders);
    expect((await books.all()).every((b) => b.fileMissing), isTrue);

    storage.files.addAll(saved);
    final spy = _SpyStorage(storage, () async => (await books.all()).where((b) => !b.fileMissing).length);
    final other = LibraryScanner(
      books: books,
      files: files,
      storage: spy,
      coversDir: Directory('${dir.path}/covers'),
      tempDir: Directory('${dir.path}/tmp'),
      concurrency: 1,
    );
    await other.scan(folders);
    // Ao copiar o 2º arquivo, o 1º livro já estava de volta na estante.
    expect(spy.visibleAtCopy, [0, 1]);
  });

  test('cópias do mesmo livro importadas ao mesmo tempo geram um livro só', () async {
    for (var i = 0; i < 6; i++) {
      storage.put('copias/dom$i.epub', buildEpub());
    }
    await scanner.scan([...folders, 'copias']);
    expect((await books.all()).where((b) => b.title == 'Dom Casmurro').length, 1);
    expect((await files.all()).where((f) => f.folderUri == 'copias').length, 6);
  });

  test('não duplica ao varrer de novo, copiar ou mover o arquivo', () async {
    final more = [...folders, 'copia', 'outra'];
    await scanner.scan(more);
    final id = (await bookTitled('Dom Casmurro')).id;
    expect((await scanner.scan(more)).added, 0);

    storage.put('copia/dom (1).epub', buildEpub());
    await scanner.scan(more);
    storage.files['outra/renomeado.epub'] = storage.files.remove('dom.epub')!;
    storage.files.remove('copia/dom (1).epub');
    await scanner.scan(more);

    expect((await books.all()).length, 2);
    final book = await bookTitled('Dom Casmurro');
    expect(book.id, id);
    expect(book.fileMissing, isFalse);
  });

  test('arquivo apagado mantém os dados e o histórico volta quando ele reaparece', () async {
    await scanner.scan(folders);
    final id = (await bookTitled('Dom Casmurro')).id;
    await books.saveDetails(
      id,
      status: ReadingStatus.finished,
      rating: 5,
      review: 'Capitu.',
      startedOn: DateTime(2026, 11, 1),
      finishedOn: DateTime(2026, 12, 2),
    );
    final reading = ReadingRepository(db);
    for (var i = 0; i < 2; i++) {
      await reading.addTime(id: 's1', bookId: id, day: '2026-12-02', startedAt: DateTime(2026, 12, 2), seconds: 30);
    }

    final bytes = storage.files.remove('dom.epub')!;
    expect((await scanner.scan(folders)).missing, 1);
    final gone = await bookTitled('Dom Casmurro');
    expect(gone.fileMissing, isTrue);
    expect(gone.author, 'Machado de Assis');
    expect(gone.rating, 5);
    expect(gone.review, 'Capitu.');
    expect(gone.startedOn, DateTime(2026, 11, 1));
    expect(gone.finishedOn, DateTime(2026, 12, 2));
    expect(File(gone.coverPath!).existsSync(), isTrue);
    expect((await reading.sessions()).single.seconds, 60);

    storage.files['dom.epub'] = bytes;
    await scanner.scan(folders);
    expect((await books.all()).length, 2);
    expect((await bookTitled('Dom Casmurro')).id, id);
    expect((await bookTitled('Dom Casmurro')).fileMissing, isFalse);
  });

  test('pasta ilegível não marca livros como apagados', () async {
    await scanner.scan(folders);
    storage.brokenFolders.add('classicos');
    final result = await scanner.scan(folders);
    expect(result.complete, isFalse);
    expect(result.missing, 0);
  });

  test('abrir um livro cujo arquivo sumiu marca como apagado', () async {
    await scanner.scan(folders);
    final store = BookFileStore(files: files, storage: storage, cacheDir: Directory('${dir.path}/books'));
    final book = await bookTitled('Dom Casmurro');
    final local = await store.open(book);
    expect(local!.existsSync(), isTrue);

    storage.files.remove('dom.epub');
    expect(await store.open(book), isNull);
    expect(local.existsSync(), isFalse);
    expect((await bookTitled('Dom Casmurro')).fileMissing, isTrue);
  });

  test('excluir o livro apaga todos os dados dele e preserva os outros', () async {
    await scanner.scan(folders);
    final store = BookFileStore(files: files, storage: storage, cacheDir: Directory('${dir.path}/books'));
    final book = await bookTitled('Dom Casmurro');
    final other = (await books.all()).firstWhere((b) => b.id != book.id);
    final cached = (await store.open(book))!;
    await ReadingRepository(db)
        .addTime(id: 's1', bookId: book.id, day: '2026-12-18', startedAt: DateTime(2026, 12, 18), seconds: 60);
    await db
        .into(db.bookmarks)
        .insert(
          BookmarksCompanion.insert(id: 'm1', bookId: book.id, position: 'p', label: 'x', createdAt: DateTime(2026)),
        );
    await db
        .into(db.highlights)
        .insert(
          HighlightsCompanion.insert(
            id: 'h1',
            bookId: book.id,
            position: 'p',
            snippet: 'x',
            color: 1,
            createdAt: DateTime(2026),
          ),
        );

    final deleted = await books.deleteWithData(book.id);
    await store.discard(deleted!);

    expect(await books.find(book.id), isNull);
    expect(await files.ofBook(book.id), isEmpty);
    expect(await db.select(db.bookmarks).get(), isEmpty);
    expect(await db.select(db.highlights).get(), isEmpty);
    expect(await ReadingRepository(db).sessions(), isEmpty);
    expect(cached.existsSync(), isFalse);
    expect(await books.find(other.id), isNotNull);
    expect(await files.ofBook(other.id), isNotEmpty);

    // O arquivo continua na pasta, mas a varredura o ignora.
    final again = await scanner.scan(folders);
    expect(again.ignored, 1);
    expect(await books.findByFingerprint(book.fingerprint), isNull);
    expect((await books.all()).length, 1);

    // Mesmo conteúdo em outro lugar também é ignorado.
    storage.put('copia.epub', buildEpub());
    await scanner.scan(folders);
    expect(await books.findByFingerprint(book.fingerprint), isNull);
  });

  test('perder a permissão não marca o livro como apagado', () async {
    await scanner.scan(folders);
    storage.access = false;
    final store = BookFileStore(files: files, storage: storage, cacheDir: Directory('${dir.path}/books'));
    expect(await store.open(await bookTitled('Dom Casmurro')), isNull);
    expect((await bookTitled('Dom Casmurro')).fileMissing, isFalse);
  });

  test('busca no aparelho lê subpastas e ignora a pasta Android', () async {
    final root = Directory('${dir.path}/device')..createSync();
    for (final path in ['Download/a.epub', 'Android/data/b.epub']) {
      File('${root.path}/$path')
        ..createSync(recursive: true)
        ..writeAsBytesSync(buildEpub());
    }
    final paths = PathStorage(root: root.path);
    final top = await paths.list(root.path);
    expect(top.map((e) => e.name), ['Download']);
    final inside = await paths.list(top.single.uri);
    expect(inside.single.name, 'a.epub');
    expect(inside.single.size, greaterThan(0));
  });

  test('status, datas, conclusão automática e validação da nota', () async {
    await scanner.scan(folders);
    final id = (await bookTitled('Dom Casmurro')).id;
    await books.markOpened(id);
    var book = (await books.find(id))!;
    expect(book.status, ReadingStatus.reading);
    expect(book.startedOn, isNotNull);

    await books.savePosition(id, position: 'epubcfi(/6/4)', progress: 1);
    book = (await books.find(id))!;
    expect(book.status, ReadingStatus.finished);
    expect(book.finishedOn, isNotNull);
    expect(book.position, 'epubcfi(/6/4)');

    expect(() => books.saveDetails(id, status: ReadingStatus.none, rating: 6), throwsArgumentError);
  });
}

/// Repassa tudo ao [FakeStorage] e anota quantos livros estavam visíveis a cada cópia.
class _SpyStorage implements StorageGateway {
  _SpyStorage(this.inner, this.visible);

  final FakeStorage inner;
  final Future<int> Function() visible;
  final visibleAtCopy = <int>[];

  @override
  Future<void> copyToFile(String uri, String path) async {
    visibleAtCopy.add(await visible());
    await inner.copyToFile(uri, path);
  }

  @override
  Future<bool> exists(String uri) => inner.exists(uri);
  @override
  Future<bool> hasDeviceAccess() => inner.hasDeviceAccess();
  @override
  Future<List<StorageEntry>> list(String uri) => inner.list(uri);
  @override
  Future<StorageEntry?> pickFolder() => inner.pickFolder();
  @override
  Future<bool> requestDeviceAccess() => inner.requestDeviceAccess();
}

void watchAllTests() {
  test('watchAll traz os livros completos, menos o índice de localizações do EPUB', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final books = BookRepository(db);
    final book = await books.create(fingerprint: 'f', title: 'Dom', author: 'M', format: BookFormat.comic);
    await books.saveEpubLocations(book.id, '{"grande":"indice"}');
    await books.markOpened(book.id);

    final listed = (await books.watchAll().first).single;
    expect(listed.id, book.id);
    expect(listed.title, 'Dom');
    expect(listed.format, BookFormat.comic);
    expect(listed.lastOpenedAt, isNotNull);
    expect(listed.status, ReadingStatus.reading);
    expect(listed.epubLocations, isNull);
    expect((await books.find(book.id))!.epubLocations, '{"grande":"indice"}');
  });
}
