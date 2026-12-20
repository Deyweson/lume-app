import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:livro_app/services/library/cover_thumbnail.dart';

Future<List<int>> _png(int width, int height) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    ui.Paint()..color = const ui.Color(0xFF336699),
  );
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

Future<ui.Image> _decode(List<int> bytes) async {
  final codec = await ui.instantiateImageCodec(Uint8List.fromList(bytes));
  return (await codec.getNextFrame()).image;
}

void main() {
  testWidgets('reduz capa grande para 240 de largura em JPEG, mantendo a proporção', (tester) async {
    await tester.runAsync(() async {
      final big = Uint8List.fromList(await _png(1200, 1800));
      final small = await shrinkCover(big);
      final image = await _decode(small);
      expect(image.width, coverWidth);
      expect(image.height, 360);
      expect(small.sublist(0, 2), [0xFF, 0xD8]);
      expect(small.length, lessThan(big.length));
    });
  });

  testWidgets('capa pequena em PNG vira JPEG, e dado inválido volta como veio', (tester) async {
    await tester.runAsync(() async {
      final tiny = Uint8List.fromList(await _png(100, 150));
      expect((await shrinkCover(tiny)).sublist(0, 2), [0xFF, 0xD8]);
      final junk = Uint8List.fromList([1, 2, 3]);
      expect(await shrinkCover(junk), junk);
    });
  });
}
