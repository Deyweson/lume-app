import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Gera um EPUB mínimo e válido, com capa e dois capítulos.
Uint8List buildEpub({String title = 'Dom Casmurro', String author = 'Machado de Assis'}) {
  final archive = Archive();
  void add(String name, List<int> bytes, {bool compress = true}) {
    // Data fixa: com a hora atual, duas "cópias" geradas em segundos diferentes teriam bytes diferentes.
    final file = ArchiveFile(name, bytes.length, bytes)..lastModTime = 0;
    if (!compress) file.compression = CompressionType.none;
    archive.addFile(file);
  }

  void addText(String name, String text, {bool compress = true}) => add(name, utf8.encode(text), compress: compress);

  String chapter(String heading) =>
      '<?xml version="1.0" encoding="utf-8"?>'
      '<html xmlns="http://www.w3.org/1999/xhtml"><head><title>$heading</title></head><body>'
      '<h1>$heading</h1>'
      '${List.generate(40, (i) => '<p>Parágrafo $i. Olhos de ressaca? Vá, de ressaca. É o que me dá ideia daquela feição nova.</p>').join()}'
      '</body></html>';

  addText('mimetype', 'application/epub+zip', compress: false);
  addText(
    'META-INF/container.xml',
    '<?xml version="1.0"?><container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">'
        '<rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles></container>',
  );
  addText(
    'OEBPS/content.opf',
    '<?xml version="1.0" encoding="utf-8"?><package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="id">'
        '<metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:identifier id="id">urn:test:$title</dc:identifier>'
        '<dc:title>$title</dc:title><dc:creator>$author</dc:creator><dc:language>pt-BR</dc:language></metadata>'
        '<manifest><item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>'
        '<item id="c1" href="c1.xhtml" media-type="application/xhtml+xml"/>'
        '<item id="c2" href="c2.xhtml" media-type="application/xhtml+xml"/>'
        '<item id="cover" href="cover.png" media-type="image/png" properties="cover-image"/></manifest>'
        '<spine><itemref idref="c1"/><itemref idref="c2"/></spine></package>',
  );
  addText(
    'OEBPS/nav.xhtml',
    '<?xml version="1.0" encoding="utf-8"?><html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops">'
        '<head><title>Sumário</title></head><body><nav epub:type="toc"><ol>'
        '<li><a href="c1.xhtml">Capítulo I</a></li><li><a href="c2.xhtml">Capítulo II</a></li></ol></nav></body></html>',
  );
  addText('OEBPS/c1.xhtml', chapter('Capítulo I'));
  addText('OEBPS/c2.xhtml', chapter('Capítulo II'));
  add(
    'OEBPS/cover.png',
    base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhWpIGQAAAABJRU5ErkJggg=='),
  );
  return ZipEncoder().encodeBytes(archive);
}

/// Gera um PDF mínimo com texto selecionável (somente ASCII).
Uint8List buildPdf({int pages = 3, String title = 'Grande Sertao', String author = 'Guimaraes Rosa'}) {
  final objects = <String>[];
  final kids = List.generate(pages, (i) => '${5 + i * 2} 0 R').join(' ');
  objects.add('<< /Type /Catalog /Pages 2 0 R >>');
  objects.add('<< /Type /Pages /Kids [$kids] /Count $pages >>');
  objects.add('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>');
  objects.add('<< /Title ($title) /Author ($author) >>');
  for (var i = 0; i < pages; i++) {
    final content = 'BT /F1 24 Tf 40 720 Td (Pagina ${i + 1}: olhos de ressaca) Tj ET';
    objects.add(
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] '
      '/Resources << /Font << /F1 3 0 R >> >> /Contents ${6 + i * 2} 0 R >>',
    );
    objects.add('<< /Length ${content.length} >>\nstream\n$content\nendstream');
  }

  final buffer = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(buffer.length);
    buffer.write('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
  }
  final xref = buffer.length;
  buffer.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final offset in offsets) {
    buffer.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  buffer.write('trailer\n<< /Size ${objects.length + 1} /Root 1 0 R /Info 4 0 R >>\nstartxref\n$xref\n%%EOF\n');
  return Uint8List.fromList(ascii.encode(buffer.toString()));
}
