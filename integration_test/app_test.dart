// Fluxo completo no aparelho. A pasta é simulada em memória, porque o seletor
// de pastas do Android depende de um toque da pessoa.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:integration_test/integration_test.dart';
import 'package:livro_app/app/app.dart';
import 'package:livro_app/app/routes/app_pages.dart';
import 'package:livro_app/app/theme/theme_controller.dart';
import 'package:livro_app/data/database/database.dart';
import 'package:livro_app/data/repositories/book_repository.dart';
import 'package:livro_app/data/repositories/file_repository.dart';
import 'package:livro_app/data/repositories/reading_repository.dart';
import 'package:livro_app/data/repositories/settings_repository.dart';
import 'package:livro_app/modules/library/library_controller.dart';
import 'package:livro_app/modules/reader/reader_controller.dart';
import 'package:livro_app/modules/shell/shell_controller.dart';
import 'package:livro_app/services/library/book_file_store.dart';
import 'package:livro_app/services/library/featured_covers.dart';
import 'package:livro_app/services/library/library_scanner.dart';
import 'package:livro_app/services/library/scan_progress.dart';
import 'package:livro_app/services/library/storage_gateway.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../test/support/fake_storage.dart';
import '../test/support/fixtures.dart';

Future<void> waitFor(WidgetTester tester, bool Function() done, String what) async {
  for (var i = 0; i < 300; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (done()) return;
  }
  fail('Tempo esgotado esperando: $what');
}

Future<void> settle(WidgetTester tester, [int seconds = 2]) async {
  for (var i = 0; i < seconds * 10; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await tester.pump();
  }
}

final captureKey = GlobalKey();

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('importar, ler e retomar', (tester) async {
    await pdfrxFlutterInitialize();
    final dir = await (await getTemporaryDirectory()).createTemp('app_test');
    final storage = FakeStorage()
      ..put('dom.epub', buildEpub())
      ..put('sub/grande.pdf', buildPdf());

    final db = Get.put(AppDatabase(NativeDatabase.memory()), permanent: true);
    final books = Get.put(BookRepository(db), permanent: true);
    final files = Get.put(FileRepository(db), permanent: true);
    final reading = Get.put(ReadingRepository(db), permanent: true);
    final settings = Get.put(SettingsRepository(db), permanent: true);
    await Get.put(ThemeController(settings), permanent: true).load();
    Get.put(ScanProgress(), permanent: true);
    Get.put(LibraryController(books, reading, files, settings), permanent: true);
    Get.put<StorageGateway>(storage, permanent: true);
    Get.put(
      LibraryScanner(
        books: books,
        files: files,
        storage: storage,
        coversDir: Directory('${dir.path}/covers'),
        tempDir: Directory('${dir.path}/tmp'),
      ),
      permanent: true,
    );
    final featuredDir = Directory('${dir.path}/hd');
    final store = Get.put(
      BookFileStore(files: files, storage: storage, cacheDir: Directory('${dir.path}/books'), featuredDir: featuredDir),
      permanent: true,
    );
    Get.put(FeaturedCovers(store, featuredDir), permanent: true);

    await tester.pumpWidget(RepaintBoundary(key: captureKey, child: const LumeApp()));
    await settle(tester);
    // O menu inferior só mostra o nome da aba ativa.
    Get.find<ShellController>().select(ShellController.library);
    await settle(tester);
    await Get.find<LibraryScanner>().scan(['']);
    await settle(tester, 5);
    final all = await books.all();
    expect(all.map((b) => b.title), containsAll(['Dom Casmurro', 'Grande Sertao']));
    final epub = all.firstWhere((b) => b.format == BookFormat.epub);
    final pdf = all.firstWhere((b) => b.format == BookFormat.pdf);
    expect(pdf.coverPath, isNotNull, reason: 'capa do PDF renderizada pelo PDFium');
    debugPrint('CAPTURAR_BIBLIOTECA');
    await settle(tester, 4);

    // ----- EPUB -----
    Get.toNamed(Routes.reader, arguments: epub.id);
    await settle(tester);
    var reader = Get.find<ReaderController>();
    await waitFor(tester, () => reader.progress.value >= 0 && reader.position.value != null, 'abrir o EPUB');
    await settle(tester, 3);
    final first = reader.position.value;
    for (var i = 0; i < 3; i++) {
      reader.epub.next();
      await settle(tester, 1);
    }
    final saved = reader.position.value!;
    expect(saved, isNot(first));
    Get.back();
    await settle(tester);
    expect((await books.find(epub.id))!.position, saved);

    Get.toNamed(Routes.reader, arguments: epub.id);
    await settle(tester, 6);
    reader = Get.find<ReaderController>();
    expect((await reader.epub.getCurrentLocation()).startCfi, saved, reason: 'EPUB retoma de onde parou');
    debugPrint('CAPTURAR_EPUB');
    await settle(tester, 4);
    Get.back();
    await settle(tester);

    // ----- PDF -----
    Get.toNamed(Routes.reader, arguments: pdf.id);
    await settle(tester);
    reader = Get.find<ReaderController>();
    await waitFor(tester, () => reader.page.value != null, 'abrir o PDF');
    await reader.pdf.goToPage(pageNumber: 2, duration: Duration.zero);
    await settle(tester);
    expect(reader.page.value, 2);
    Get.back();
    await settle(tester);

    Get.toNamed(Routes.reader, arguments: pdf.id);
    await settle(tester, 4);
    reader = Get.find<ReaderController>();
    expect(reader.page.value, 2, reason: 'PDF retoma de onde parou');
    debugPrint('CAPTURAR_PDF');
    await settle(tester, 4);
    Get.back();
    await settle(tester);

    final seconds = (await reading.sessions()).fold(0, (total, s) => total + s.seconds);
    expect(seconds, greaterThan(5), reason: 'tempo de leitura contado');
    Get.until((route) => route.isFirst);
    await settle(tester);
    debugPrint('CAPTURAR_INICIO');
    await settle(tester, 4);
  });
}
