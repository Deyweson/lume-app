// Gera os prints usados no guia em PDF. Rodar com:
//   flutter test test/screenshots/screenshots_test.dart --dart-define=SHOTS_DIR=/caminho/da/pasta
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:image/image.dart' as img;
import 'package:livro_app/app/app.dart';
import 'package:livro_app/app/routes/app_pages.dart';
import 'package:livro_app/app/theme/theme_controller.dart';
import 'package:livro_app/data/database/database.dart';
import 'package:livro_app/data/repositories/book_repository.dart';
import 'package:livro_app/data/repositories/file_repository.dart';
import 'package:livro_app/data/repositories/reading_repository.dart';
import 'package:livro_app/data/repositories/settings_repository.dart';
import 'package:livro_app/modules/library/library_controller.dart';
import 'package:livro_app/modules/shell/shell_controller.dart';
import 'package:livro_app/services/library/book_file_store.dart';
import 'package:livro_app/services/library/featured_covers.dart';
import 'package:livro_app/services/library/library_scanner.dart';
import 'package:livro_app/services/library/scan_progress.dart';
import 'package:livro_app/services/library/storage_gateway.dart';

import '../support/fake_storage.dart';

final _out = Directory(const String.fromEnvironment('SHOTS_DIR', defaultValue: '/tmp/lume_shots'));

/// Fontes reais do app (Lato, Crimson Pro, Source Code Pro) e dos ícones, lidas de [_fontsDir].
/// O google_fonts não acessa a rede nos testes, então registramos os arquivos com os nomes que ele usa.
final _fontsDir = const String.fromEnvironment('FONTS_DIR', defaultValue: '/tmp/lume_fonts');

Future<void> _loadFonts() async {
  Future<void> load(String family, String path) async {
    final bytes = File(path).readAsBytesSync();
    final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }

  await load('Roboto', '$_fontsDir/Roboto-Medium.ttf');
  await load('MaterialIcons', '$_fontsDir/MaterialIcons-Regular.otf');
  for (final w in ['regular', '100', '200', '300', '400', '500']) {
    await load('Lato_$w', '$_fontsDir/Lato-Regular.ttf');
  }
  for (final w in ['600', '700', '800', '900']) {
    await load('Lato_$w', '$_fontsDir/Lato-Bold.ttf');
  }
  for (final w in ['regular', '200', '300', '400', '500', '600', '700', '800', '900']) {
    await load('CrimsonPro_$w', '$_fontsDir/CrimsonPro[wght].ttf');
    await load('SourceCodePro_$w', '$_fontsDir/SourceCodePro[wght].ttf');
  }
}

Uint8List _cover(String title, int rgb) {
  final image = img.Image(width: 400, height: 600);
  img.fill(image, color: img.ColorRgb8((rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255));
  img.fillRect(image, x1: 24, y1: 24, x2: 376, y2: 30, color: img.ColorRgb8(255, 255, 255));
  var y = 220;
  // A fonte embutida do pacote image só tem letras sem acento.
  const from = 'ãâáàéêíóôõúçÃÉÍÓÚÇ';
  const to =
      'aaaaeeiooouc'
      'AEIOUC';
  var plain = title;
  for (var i = 0; i < from.length; i++) {
    plain = plain.replaceAll(from[i], to[i]);
  }
  for (final line in plain.split('\n')) {
    img.drawString(image, line, font: img.arial48, x: 24, y: y, color: img.ColorRgb8(255, 255, 255));
    y += 60;
  }
  return Uint8List.fromList(img.encodePng(image));
}

Future<void> _shot(WidgetTester tester, GlobalKey key, String name) async {
  await tester.pump(const Duration(seconds: 2));
  await tester.pump(const Duration(milliseconds: 400));
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump(const Duration(milliseconds: 100));
  }
  debugPrint('IMG $name live=${imageCache.liveImageCount} cached=${imageCache.currentSize}');
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    _out.createSync(recursive: true);
    File('${_out.path}/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('prints do guia', skip: !File('$_fontsDir/Lato-Regular.ttf').existsSync(), (tester) async {
    await _loadFonts();
    // Sem rede nos testes: as fontes do Google não carregam e o texto usa a Arial.
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      if (!details.exceptionAsString().contains('google_fonts')) previous?.call(details);
    };
    addTearDown(() => FlutterError.onError = previous);
    final key = GlobalKey();
    tester.view
      ..physicalSize = const Size(1080, 2200)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final dir = Directory.systemTemp.createTempSync('lume_shots');
    final covers = Directory('${dir.path}/covers')..createSync();

    // Dados de exemplo.
    final db = AppDatabase(NativeDatabase.memory());
    final books = Get.put(BookRepository(db));
    final files = Get.put(FileRepository(db));
    final reading = Get.put(ReadingRepository(db));
    final settings = Get.put(SettingsRepository(db));
    await Get.put(ThemeController(settings)).load();
    final storage = Get.put<StorageGateway>(FakeStorage());
    Get.put(ScanProgress());
    Get.put(
      LibraryScanner(
        books: books,
        files: files,
        storage: storage,
        coversDir: covers,
        tempDir: Directory('${dir.path}/tmp'),
      ),
    );
    final featuredDir = Directory('${dir.path}/hd')..createSync();
    Get.put(
      BookFileStore(files: files, storage: storage, cacheDir: Directory('${dir.path}/cache'), featuredDir: featuredDir),
    );
    Get.put(FeaturedCovers(Get.find<BookFileStore>(), featuredDir));

    final samples = [
      ('Dom Casmurro', 'Machado de Assis', 0x8A3B12, 0.42, ReadingStatus.reading, BookFormat.epub),
      ('Grande Sertão:\nVeredas', 'Guimarães Rosa', 0x1F4E5F, 1.0, ReadingStatus.finished, BookFormat.epub),
      ('Capitães da\nAreia', 'Jorge Amado', 0x5B2A86, 0.0, ReadingStatus.wantToRead, BookFormat.epub),
      ('Vidas Secas', 'Graciliano Ramos', 0x2E6B3A, 1.0, ReadingStatus.finished, BookFormat.pdf),
      ('O Cortiço', 'Aluísio Azevedo', 0xA23E48, 0.0, ReadingStatus.none, BookFormat.pdf),
      ('A Hora da\nEstrela', 'Clarice Lispector', 0x34495E, 0.0, ReadingStatus.none, BookFormat.epub),
    ];
    final now = DateTime.now();
    String day(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final ids = <String>[];
    for (var i = 0; i < samples.length; i++) {
      final (title, author, color, progress, status, format) = samples[i];
      final book = await books.create(
        fingerprint: 'fp$i',
        title: title.replaceAll('\n', ' '),
        author: author,
        format: format,
      );
      ids.add(book.id);
      final cover = File('${covers.path}/$i.png')..writeAsBytesSync(_cover(title, color));
      await books.setCover(book.id, cover.path);
      // Capa em alta já pronta: o app não precisa abrir o arquivo do livro.
      File('${featuredDir.path}/${book.id}.jpg').writeAsBytesSync(_cover(title, color));
      await files.save(
        uri: 'livros/$i',
        bookId: book.id,
        relativePath: 'livros/$i',
        size: 1,
        modifiedAt: 1,
        folderUri: 'livros',
      );
      if (status != ReadingStatus.none) {
        await books.saveDetails(
          book.id,
          status: status,
          rating: status == ReadingStatus.finished ? 5 : null,
          review: status == ReadingStatus.finished ? 'Uma leitura marcante, que vale reler.' : null,
          startedOn: status == ReadingStatus.wantToRead ? null : now.subtract(const Duration(days: 20)),
          finishedOn: status == ReadingStatus.finished ? now.subtract(const Duration(days: 3)) : null,
        );
      }
      if (progress > 0) {
        await books.markOpened(book.id);
        await books.savePosition(
          book.id,
          position: '10',
          progress: progress,
          currentPage: (progress * 320).round(),
          pageCount: 320,
        );
      }
    }
    // O livro em leitura é o último aberto, então vai para o Início.
    await files.refreshMissing();
    await (db.update(db.books)..where((b) => b.id.equals(ids[0]))).write(
      BooksCompanion(lastOpenedAt: drift.Value(DateTime.now().add(const Duration(days: 1)))),
    );
    for (var d = 0; d < 12; d++) {
      final date = now.subtract(Duration(days: d));
      await reading.addTime(
        id: 's$d',
        bookId: ids[d % 2],
        day: day(date),
        startedAt: date,
        seconds: (15 + (d * 7) % 35) * 60,
      );
    }
    await settings.addFolder('livros', 'Livros');
    // A biblioteca nasce depois dos dados, para já abrir completa.
    Get.put(LibraryController(books, reading, files, settings));

    await tester.pumpWidget(RepaintBoundary(key: key, child: const LumeApp()));
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.pump(const Duration(seconds: 1));

    await _shot(tester, key, '01_inicio');
    final shell = Get.find<ShellController>();
    for (final (i, name) in [(1, '02_biblioteca'), (2, '03_metricas'), (3, '04_ajustes')]) {
      shell.select(i);
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pump(const Duration(seconds: 1));
      await _shot(tester, key, name);
    }

    Get.toNamed(Routes.bookDetails, arguments: ids[1]);
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(seconds: 1));
    await _shot(tester, key, '05_detalhes');

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
  });
}
