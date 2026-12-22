import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:pdfrx/pdfrx.dart';
import 'package:xml/xml.dart';

import '../../data/database/database.dart';
import 'comic_archive.dart';

const unknownAuthor = 'Autor desconhecido';

class BookMetadata {
  const BookMetadata({this.title, this.author, this.cover, this.coverExtension = 'png'});

  final String? title;
  final String? author;
  final Uint8List? cover;
  final String coverExtension;
}

typedef MetadataReader = Future<BookMetadata> Function(File file, BookFormat format);

Future<String> fingerprintOf(File file) {
  final path = file.path;
  return Isolate.run(() async => (await sha256.bind(File(path).openRead()).first).toString());
}

Future<BookMetadata> readMetadata(File file, BookFormat format) async {
  final path = file.path;
  if (format == BookFormat.epub) return Isolate.run(() => readEpubMetadata(path));
  if (format == BookFormat.comic) return readComicMetadata(path);

  final info = await Isolate.run(() => readPdfInfoFile(path));
  return BookMetadata(title: info.title, author: info.author, cover: await renderPdfCover(path));
}

BookMetadata readEpubMetadata(String path) {
  final input = InputFileStream(path);
  try {
    final archive = ZipDecoder().decodeStream(input);
    Uint8List? bytesOf(String name) => archive.findFile(name)?.readBytes();
    XmlDocument xmlOf(String name) => XmlDocument.parse(utf8.decode(bytesOf(name)!, allowMalformed: true));

    final opfPath = xmlOf('META-INF/container.xml')
        .findAllElements('rootfile', namespaceUri: '*')
        .first
        .getAttribute('full-path')!;
    final opf = xmlOf(opfPath);

    String? textOf(String tag) {
      for (final element in opf.findAllElements(tag, namespaceUri: '*')) {
        final text = element.innerText.trim();
        if (text.isNotEmpty) return text;
      }
      return null;
    }

    final items = opf.findAllElements('item', namespaceUri: '*').toList();
    final coverId = opf
        .findAllElements('meta', namespaceUri: '*')
        .where((m) => m.getAttribute('name') == 'cover')
        .map((m) => m.getAttribute('content'))
        .firstOrNull;
    final cover =
        items.where((i) => (i.getAttribute('properties') ?? '').split(' ').contains('cover-image')).firstOrNull ??
        // Há EPUBs em que esse id é a página XHTML da capa, não a imagem.
        items
            .where((i) => i.getAttribute('id') == coverId && (i.getAttribute('media-type') ?? '').startsWith('image/'))
            .firstOrNull ??
        items
            .where(
              (i) =>
                  (i.getAttribute('media-type') ?? '').startsWith('image/') &&
                  (i.getAttribute('id') ?? '').toLowerCase().contains('cover'),
            )
            .firstOrNull;

    Uint8List? coverBytes;
    var extension = 'png';
    final href = cover?.getAttribute('href');
    if (href != null) {
      final name = p.posix.normalize(p.posix.join(p.posix.dirname(opfPath), Uri.decodeFull(href)));
      coverBytes = bytesOf(name);
      extension = p.posix.extension(name).replaceFirst('.', '').toLowerCase();
    }
    return BookMetadata(
      title: textOf('title'),
      author: textOf('creator'),
      cover: coverBytes,
      coverExtension: extension,
    );
  } finally {
    input.closeSync();
  }
}

/// Lê título e autor do dicionário /Info. Nem todo PDF o expõe em texto puro;
/// nesse caso o nome do arquivo é usado como título.
({String? title, String? author}) readPdfInfo(Uint8List bytes) {
  final content = latin1.decode(bytes);
  return _pdfInfo(() => [content]);
}

/// O mesmo que [readPdfInfo], lendo o arquivo em blocos: um PDF grande não vai inteiro para a memória.
({String? title, String? author}) readPdfInfoFile(String path, {int chunkSize = 4 << 20, int overlap = 64 << 10}) {
  final file = File(path).openSync();
  try {
    return _pdfInfo(() sync* {
      var end = file.lengthSync();
      while (end > 0) {
        final start = end > chunkSize ? end - chunkSize : 0;
        file.setPositionSync(start);
        yield latin1.decode(file.readSync(end - start));
        if (start == 0) break;
        // A sobreposição não deixa um trecho cortado na divisa passar despercebido.
        end = start + overlap;
      }
    });
  } finally {
    file.closeSync();
  }
}

/// [chunks] devolve o conteúdo do fim para o começo: vale a última ocorrência, quase sempre perto do fim.
({String? title, String? author}) _pdfInfo(Iterable<String> Function() chunks) {
  RegExpMatch? lastMatch(RegExp pattern) {
    for (final chunk in chunks()) {
      final match = pattern.allMatches(chunk).lastOrNull;
      if (match != null) return match;
    }
    return null;
  }

  final reference = lastMatch(RegExp(r'/Info\s+(\d+)\s+(\d+)\s+R'));
  if (reference == null) return (title: null, author: null);
  final object = lastMatch(RegExp('(?<![0-9])${reference[1]}\\s+${reference[2]}\\s+obj(.*?)endobj', dotAll: true))?[1];
  if (object == null) return (title: null, author: null);
  return (title: _pdfString(object, 'Title'), author: _pdfString(object, 'Author'));
}

String? _pdfString(String object, String key) {
  final match = RegExp('/$key\\s*(?:\\(((?:\\\\.|[^\\\\)])*)\\)|<([0-9A-Fa-f\\s]*)>)', dotAll: true).firstMatch(object);
  if (match == null) return null;
  List<int> raw;
  if (match[1] != null) {
    const escapes = {'n': '\n', 'r': '\r', 't': '\t'};
    raw = match[1]!.replaceAllMapped(RegExp(r'\\([0-7]{1,3}|.)', dotAll: true), (m) {
      final value = m[1]!;
      final octal = int.tryParse(value, radix: 8);
      return octal != null ? String.fromCharCode(octal & 0xFF) : escapes[value] ?? value;
    }).codeUnits;
  } else {
    final hex = match[2]!.replaceAll(RegExp(r'\s'), '');
    raw = [for (var i = 0; i + 1 < hex.length; i += 2) int.parse(hex.substring(i, i + 2), radix: 16)];
  }
  final text = raw.length >= 2 && raw[0] == 0xFE && raw[1] == 0xFF
      ? String.fromCharCodes([for (var i = 2; i + 1 < raw.length; i += 2) (raw[i] << 8) | raw[i + 1]])
      : latin1.decode(raw);
  final trimmed = text.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// Renderiza a primeira página do PDF como capa (PNG) com [width] pixels de largura.
Future<Uint8List?> renderPdfCover(String path, {double width = 360}) async {
  PdfDocument? document;
  try {
    await pdfrxFlutterInitialize();
    document = await PdfDocument.openFile(path);
    final page = document.pages.first;
    final image = await page.renderForDisplay(
      fullWidth: width,
      fullHeight: width * page.height / page.width,
      backgroundColor: 0xFFFFFFFF,
    );
    if (image == null) return null;
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  } catch (_) {
    return null; // PDF protegido ou corrompido: fica sem capa.
  } finally {
    await document?.dispose();
  }
}

/// HQ não traz título nem autor; a capa é a primeira página.
Future<BookMetadata> readComicMetadata(String path) async {
  try {
    final cover = await readComicCover(path);
    if (cover == null) return const BookMetadata();
    return BookMetadata(
      cover: cover.bytes,
      coverExtension: p.posix.extension(cover.name).replaceFirst('.', '').toLowerCase(),
    );
  } catch (_) {
    return const BookMetadata(); // Arquivo corrompido ou protegido: fica sem capa.
  }
}
