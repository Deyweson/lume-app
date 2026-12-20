import 'dart:isolate';
import 'dart:typed_data';

import 'package:koni_archive/io.dart';
import 'package:path/path.dart' as p;

const _imageExtensions = {'.jpg', '.jpeg', '.png', '.webp', '.gif', '.bmp'};

/// Páginas de uma HQ (CBZ ou CBR) na ordem de leitura: imagens por nome, com números naturais
/// (`2.jpg` antes de `10.jpg`).
Future<List<String>> listComicPages(String path) => Isolate.run(() async {
  final archive = await openArchiveFile(path);
  try {
    final names = [
      for (final entry in archive.files)
        if (_imageExtensions.contains(p.posix.extension(entry.path).toLowerCase()) &&
            !p.posix.basename(entry.path).startsWith('.') &&
            !entry.path.startsWith('__MACOSX/'))
          entry.path,
    ]..sort(naturalCompare);
    return names;
  } finally {
    await archive.close();
  }
});

/// Nome e bytes da primeira página, abrindo o arquivo uma só vez (importar centenas de HQs pesa nisso).
Future<({String name, Uint8List bytes})?> readComicCover(String path) => Isolate.run(() async {
  final archive = await openArchiveFile(path);
  try {
    final names = [
      for (final entry in archive.files)
        if (_imageExtensions.contains(p.posix.extension(entry.path).toLowerCase()) &&
            !p.posix.basename(entry.path).startsWith('.') &&
            !entry.path.startsWith('__MACOSX/'))
          entry.path,
    ]..sort(naturalCompare);
    if (names.isEmpty) return null;
    return (name: names.first, bytes: await archive.readBytes(archive.entry(names.first)!, maxSize: 100 << 20));
  } finally {
    await archive.close();
  }
});

/// Lê uma página inteira; reabre o arquivo em outro isolate para a leitura não travar a tela.
Future<Uint8List> readComicPage(String path, String name) => Isolate.run(() async {
  final archive = await openArchiveFile(path);
  try {
    return await archive.readBytes(archive.entry(name)!, maxSize: 100 << 20);
  } finally {
    await archive.close();
  }
});

int naturalCompare(String a, String b) {
  final left = RegExp(r'\d+|\D+').allMatches(a.toLowerCase()).map((m) => m[0]!).toList();
  final right = RegExp(r'\d+|\D+').allMatches(b.toLowerCase()).map((m) => m[0]!).toList();
  for (var i = 0; i < left.length && i < right.length; i++) {
    final x = left[i], y = right[i];
    final nx = int.tryParse(x), ny = int.tryParse(y);
    final result = nx != null && ny != null ? nx.compareTo(ny) : x.compareTo(y);
    if (result != 0) return result;
  }
  return left.length.compareTo(right.length);
}
