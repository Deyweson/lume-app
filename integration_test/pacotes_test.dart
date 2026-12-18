// Verifica, num aparelho real, se os pacotes dão suporte a marcadores e destaques.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_epub_viewer/flutter_epub_viewer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../test/support/fixtures.dart';

Future<void> pumpUntil(WidgetTester tester, bool Function() done, String what) async {
  for (var i = 0; i < 300; i++) {
    if (done()) return;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await tester.pump();
  }
  fail('Tempo esgotado esperando: $what');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('EPUB: marcador (CFI) e destaque', (tester) async {
    final file = File('${(await getTemporaryDirectory()).path}/spike.epub')..writeAsBytesSync(buildEpub());
    final controller = EpubController();
    var loaded = false;
    var located = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EpubViewer(
            epubController: controller,
            epubSource: EpubSource.fromFile(file),
            onEpubLoaded: () => loaded = true,
            onLocationLoaded: () => located = true,
          ),
        ),
      ),
    );
    await pumpUntil(tester, () => loaded && located, 'carregar o EPUB');

    final start = await controller.getCurrentLocation();
    controller.next();
    await Future<void>.delayed(const Duration(seconds: 1));
    final bookmark = await controller.getCurrentLocation();
    expect(bookmark.startCfi, isNot(start.startCfi));
    controller.display(cfi: start.startCfi);
    await Future<void>.delayed(const Duration(seconds: 1));
    controller.display(cfi: bookmark.startCfi);
    await Future<void>.delayed(const Duration(seconds: 1));
    expect((await controller.getCurrentLocation()).startCfi, bookmark.startCfi);

    final hits = await controller.search(query: 'ressaca');
    expect(hits, isNotEmpty);
    controller.display(cfi: hits.first.cfi);
    await Future<void>.delayed(const Duration(seconds: 1));
    controller.addHighlight(cfi: hits.first.cfi);
    await Future<void>.delayed(const Duration(seconds: 1));
    await tester.pump();
    expect(await controller.getRectFromCfi(hits.first.cfi), isNotNull);
    debugPrint('CAPTURAR_EPUB');
    await Future<void>.delayed(const Duration(seconds: 6));
    controller.removeHighlight(cfi: hits.first.cfi);
  });

  testWidgets('PDF: marcador (página) e destaque desenhado sobre o texto', (tester) async {
    await pdfrxFlutterInitialize();
    final file = File('${(await getTemporaryDirectory()).path}/spike.pdf')..writeAsBytesSync(buildPdf());
    final controller = PdfViewerController();
    final rects = <PdfRect>[];
    var ready = false;
    var painted = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PdfViewer.file(
            file.path,
            controller: controller,
            params: PdfViewerParams(
              onViewerReady: (_, _) => ready = true,
              pagePaintCallbacks: [
                (canvas, pageRect, page) {
                  if (page.pageNumber != 2) return;
                  for (final rect in rects) {
                    painted++;
                    canvas.drawRect(
                      rect.toRectInDocument(page: page, pageRect: pageRect),
                      Paint()..color = Colors.yellow.withValues(alpha: 0.4),
                    );
                  }
                },
              ],
            ),
          ),
        ),
      ),
    );
    await pumpUntil(tester, () => ready, 'abrir o PDF');
    expect(controller.pageCount, 3);

    await controller.goToPage(pageNumber: 2, duration: Duration.zero);
    await tester.pump(const Duration(milliseconds: 300));
    expect(controller.pageNumber, 2);

    final text = await controller.pages[1].loadStructuredText();
    final start = text.fullText.indexOf('ressaca');
    expect(start, greaterThanOrEqualTo(0));
    final range = PdfPageTextRange(pageText: text, start: start, end: start + 'ressaca'.length);
    expect(range.text, 'ressaca');
    rects.add(range.bounds);
    controller.invalidate();
    await pumpUntil(tester, () => painted > 0, 'desenhar o destaque');
    debugPrint('CAPTURAR_PDF');
    await Future<void>.delayed(const Duration(seconds: 6));
  });
}
