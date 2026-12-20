import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_app/services/library/comic_archive.dart';
import 'package:livro_app/services/library/library_scanner.dart';
import 'package:livro_app/data/database/database.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('comic_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('lista as páginas do CBZ em ordem natural e ignora o que não é imagem', () async {
    final archive = Archive();
    for (final name in ['10.jpg', '2.jpg', '1.png', 'info.txt', '__MACOSX/1.jpg', 'cap/3.webp']) {
      archive.addFile(ArchiveFile(name, 3, [1, 2, 3]));
    }
    final file = File('${dir.path}/hq.cbz')..writeAsBytesSync(ZipEncoder().encodeBytes(archive));

    expect(await listComicPages(file.path), ['1.png', '2.jpg', '10.jpg', 'cap/3.webp']);
    expect(await readComicPage(file.path, '2.jpg'), [1, 2, 3]);
  });

  test('reconhece cbz e cbr na biblioteca', () {
    expect(LibraryScanner.formatOf('a.CBR'), BookFormat.comic);
    expect(LibraryScanner.formatOf('a.cbz'), BookFormat.comic);
  });
}
