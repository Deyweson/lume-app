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
  late AppDatabase db;
  late BookRepository books;
  late FileRepository files;
  late FakeStorage storage;
  late Directory dir;
  late LibraryScanner scanner;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    books = BookRepository(db);
    files = FileRepository(db);
    storage = FakeStorage()
      ..put('dom.epub', buildEpub())
      ..put('classicos/sub/grande.pdf', buildPdf())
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

  test('importa EPUB e PDF das subpastas, com título, autor e capa', () async {
    final result = await scanner.scan(['']);
    expect(result.added, 2);
    final epub = await bookTitled('Dom Casmurro');
    expect(epub.author, 'Machado de Assis');
    expect(File(epub.coverPath!).existsSync(), isTrue);
    expect((await bookTitled('Grande Sertao')).author, 'Guimaraes Rosa');
  });

  test('não duplica ao varrer de novo, copiar ou mover o arquivo', () async {
    await scanner.scan(['']);
    final id = (await bookTitled('Dom Casmurro')).id;
    expect((await scanner.scan([''])).added, 0);

    storage.put('copia/dom (1).epub', buildEpub());
    await scanner.scan(['']);
    storage.files['outra/renomeado.epub'] = storage.files.remove('dom.epub')!;
    storage.files.remove('copia/dom (1).epub');
    await scanner.scan(['']);

    expect((await books.all()).length, 2);
    final book = await bookTitled('Dom Casmurro');
    expect(book.id, id);
    expect(book.fileMissing, isFalse);
  });

  test('arquivo apagado mantém os dados e o histórico volta quando ele reaparece', () async {
    await scanner.scan(['']);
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
    expect((await scanner.scan([''])).missing, 1);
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
    await scanner.scan(['']);
    expect((await books.all()).length, 2);
    expect((await bookTitled('Dom Casmurro')).id, id);
    expect((await bookTitled('Dom Casmurro')).fileMissing, isFalse);
  });

  test('subpasta ilegível não marca livros como apagados', () async {
    await scanner.scan(['']);
    storage.brokenFolders.add('classicos');
    final result = await scanner.scan(['']);
    expect(result.complete, isFalse);
    expect(result.missing, 0);
  });

  test('abrir um livro cujo arquivo sumiu marca como apagado', () async {
    await scanner.scan(['']);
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
    await scanner.scan(['']);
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
    final again = await scanner.scan(['']);
    expect(again.ignored, 1);
    expect(await books.findByFingerprint(book.fingerprint), isNull);
    expect((await books.all()).length, 1);

    // Mesmo conteúdo em outro lugar também é ignorado.
    storage.put('copia.epub', buildEpub());
    await scanner.scan(['']);
    expect(await books.findByFingerprint(book.fingerprint), isNull);
  });

  test('perder a permissão não marca o livro como apagado', () async {
    await scanner.scan(['']);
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
    await scanner.scan(['']);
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
