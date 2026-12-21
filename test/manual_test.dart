import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_app/data/database/database.dart';
import 'package:livro_app/data/repositories/book_repository.dart';
import 'package:livro_app/data/repositories/file_repository.dart';
import 'package:livro_app/data/repositories/settings_repository.dart';
import 'package:livro_app/services/library/book_file_store.dart';
import 'package:livro_app/services/library/manual_book.dart';

import 'support/fake_storage.dart';
import 'support/fixtures.dart';

class _Bundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    expect(key, ManualBook.assetPath);
    return ByteData.sublistView(buildPdf(title: 'Manual Lume', author: 'Lume'));
  }
}

void main() {
  late AppDatabase db;
  late BookRepository books;
  late FileRepository files;
  late ManualService manual;
  late Directory dir;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    books = BookRepository(db);
    files = FileRepository(db);
    dir = Directory.systemTemp.createTempSync('lume_manual');
    manual = ManualService(
      books: books,
      settings: SettingsRepository(db),
      dir: Directory('${dir.path}/manual'),
      bundle: _Bundle(),
    );
  });

  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  Future<Book?> inLibrary() => books.findByFingerprint(ManualBook.fingerprint);
  Directory covers() => Directory('${dir.path}/covers');

  test('o manual entra na biblioteca na primeira abertura e não duplica', () async {
    await manual.seed(coversDir: covers());
    await manual.seed(coversDir: covers());

    final all = await books.all();
    expect(all, hasLength(1));
    expect(all.single.title, 'Manual Lume');
    expect(all.single.format, BookFormat.pdf);
  });

  test('sem arquivo na pasta do usuário, o manual não é marcado como apagado', () async {
    await manual.seed(coversDir: covers());
    await files.refreshMissing();
    expect((await inLibrary())!.fileMissing, isFalse);
  });

  test('excluído, o manual não volta, mas abre pelos Ajustes sem entrar na biblioteca', () async {
    await manual.seed(coversDir: covers());
    final book = (await inLibrary())!;
    expect(await manual.idToOpen(), book.id);

    await books.deleteWithData(book.id);
    await manual.seed(coversDir: covers());

    expect(await inLibrary(), isNull);
    expect(await manual.idToOpen(), ManualBook.virtualId);
    final store = BookFileStore(
      files: files,
      storage: FakeStorage(),
      cacheDir: Directory('${dir.path}/cache'),
      manual: manual,
    );
    final file = await store.open(ManualBook.virtual());
    expect(file, isNotNull);
    expect(utf8.decode(file!.readAsBytesSync().sublist(0, 4)), '%PDF');
    expect(await books.all(), isEmpty);
  });

  test('o arquivo do manual vem do app e é reaproveitado', () async {
    final first = await manual.file();
    final modified = first.lastModifiedSync();
    final second = await manual.file();
    expect(second.path, first.path);
    expect(second.lastModifiedSync(), modified);
  });
}
