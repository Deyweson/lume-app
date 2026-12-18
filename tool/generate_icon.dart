// Gera os ícones do Android a partir de assets/icon/lume_source.png.
// Uso: flutter test tool/generate_icon.dart && dart run flutter_launcher_icons
//
// A imagem de origem tem cantos arredondados e fundo branco fora do quadrado.
// Aqui o livro é separado do fundo terracota para virar o primeiro plano do
// ícone adaptativo; o fundo vira uma cor sólida.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

const _size = 1024;

Future<ui.Image> _fromPixels(Uint8List pixels) {
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(pixels, _size, _size, ui.PixelFormat.rgba8888, done.complete);
  return done.future;
}

Future<void> _savePng(String path, ui.Image image) async {
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  test('gera o ícone', () async {
    final codec = await ui.instantiateImageCodec(File('assets/icon/lume_source.png').readAsBytesSync());
    final source = (await codec.getNextFrame()).image;
    final data = (await source.toByteData(format: ui.ImageByteFormat.rawRgba))!;

    int channel(int x, int y, int c) => data.getUint8((y * _size + x) * 4 + c);

    // Cor do fundo, amostrada ao lado do livro.
    final bg = [for (var c = 0; c < 3; c++) channel(95, 512, c)];
    stdout.writeln('fundo: #${bg.map((v) => v.toRadixString(16).padLeft(2, '0')).join()}');

    // Primeiro plano: opacidade pela distância até a cor do fundo, só na
    // região do livro (descarta os cantos brancos).
    final art = Uint8List(_size * _size * 4);
    for (var y = 150; y < 860; y++) {
      for (var x = 140; x < 884; x++) {
        final dr = channel(x, y, 0) - bg[0];
        final dg = channel(x, y, 1) - bg[1];
        final db = channel(x, y, 2) - bg[2];
        final dist = math.sqrt((dr * dr + dg * dg + db * db).toDouble());
        final t = ((dist - 25) / 60).clamp(0.0, 1.0);
        final alpha = t * t * (3 - 2 * t);
        final i = (y * _size + x) * 4;
        art[i] = channel(x, y, 0);
        art[i + 1] = channel(x, y, 1);
        art[i + 2] = channel(x, y, 2);
        art[i + 3] = (alpha * 255).round();
      }
    }
    final artImage = await _fromPixels(art);

    ui.Image scaled(double scale) {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.translate(_size / 2, _size / 2);
      canvas.scale(scale);
      canvas.translate(-_size / 2, -_size / 2);
      canvas.drawImage(artImage, ui.Offset.zero, ui.Paint()..filterQuality = ui.FilterQuality.high);
      return recorder.endRecording().toImageSync(_size, _size);
    }

    // Adaptativo: o launcher corta em círculo/gota; a zona segura é ~66%.
    await _savePng('assets/icon/icon_foreground.png', scaled(0.8));

    // Ícone legado (Android antigo): quadrado sem cantos brancos.
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, _size.toDouble(), _size.toDouble()),
      ui.Paint()..color = ui.Color.fromARGB(255, bg[0], bg[1], bg[2]),
    );
    canvas.drawImage(scaled(0.95), ui.Offset.zero, ui.Paint());
    await _savePng('assets/icon/icon.png', recorder.endRecording().toImageSync(_size, _size));
  });
}
