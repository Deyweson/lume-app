import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

/// Largura da capa guardada (JPEG); basta para a maior capa da estante.
const coverWidth = 240;

/// Largura da capa em destaque na tela inicial, guardada à parte e só do livro atual.
const featuredCoverWidth = 900;

bool _isJpeg(Uint8List bytes) => bytes.length > 3 && bytes[0] == 0xFF && bytes[1] == 0xD8;

/// Reduz a capa para [coverWidth] de largura e a guarda como JPEG (uns 20 a 30 KB).
/// A leitura usa o decodificador do sistema; só a compressão roda em outro isolate.
/// Capa já pequena ou ilegível volta como veio.
Future<Uint8List> shrinkCover(Uint8List bytes, {int width = coverWidth, int quality = 80}) async {
  ui.ImmutableBuffer? buffer;
  ui.Codec? codec;
  try {
    buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    final wide = descriptor.width > width;
    descriptor.dispose();
    if (!wide && _isJpeg(bytes) && (width > coverWidth || bytes.length < 60 * 1024)) return bytes;
    codec = await ui.instantiateImageCodec(bytes, targetWidth: wide ? width : null);
    final frame = await codec.getNextFrame();
    final outWidth = frame.image.width, outHeight = frame.image.height;
    final pixels = (await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
    frame.image.dispose();
    return await Isolate.run(() => _encodeJpeg(pixels, outWidth, outHeight, quality));
  } catch (_) {
    return bytes;
  } finally {
    codec?.dispose();
    buffer?.dispose();
  }
}

/// JPEG não tem transparência: o fundo transparente vira branco.
Uint8List _encodeJpeg(Uint8List rgba, int width, int height, int quality) {
  for (var i = 0; i < rgba.length; i += 4) {
    final alpha = rgba[i + 3];
    if (alpha == 255) continue;
    for (var c = 0; c < 3; c++) {
      rgba[i + c] = (rgba[i + c] * alpha + 255 * (255 - alpha)) ~/ 255;
    }
  }
  final image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: rgba.buffer,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  return img.encodeJpg(image, quality: quality);
}

/// Refaz no novo formato as capas guardadas antes (grandes ou em PNG). Roda uma vez, com pausa entre
/// uma capa e outra para a tela não travar.
Future<void> shrinkSavedCovers(Directory dir) async {
  if (!await dir.exists()) return;
  await for (final entity in dir.list()) {
    if (entity is! File) continue;
    try {
      final original = await entity.readAsBytes();
      if (_isJpeg(original) && original.length < 60 * 1024) continue;
      final small = await shrinkCover(original);
      if (small.length < original.length) await entity.writeAsBytes(small);
    } catch (_) {
      // Capa ilegível: fica como está.
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}
