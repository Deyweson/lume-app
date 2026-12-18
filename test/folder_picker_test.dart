import 'package:flutter_test/flutter_test.dart';
import 'package:livro_app/modules/folder_picker/folder_picker_controller.dart';

import 'support/fake_storage.dart';
import 'support/fixtures.dart';

void main() {
  test('navega até Download, conta os livros e volta', () async {
    const root = FolderPickerController.root;
    final storage = FakeStorage()
      ..put('$root/Download/a.PDF', buildPdf())
      ..put('$root/Download/series/b.epub', buildEpub())
      ..put('$root/.oculta/c.pdf', buildPdf());
    final picker = FolderPickerController(storage);

    await picker.open(root);
    expect(picker.folders.map((f) => f.name), ['Download']);

    await picker.open(picker.folders.single.uri);
    expect(picker.name, 'Download');
    expect(picker.bookCount.value, 1);
    expect(picker.folders.map((f) => f.name), ['series']);

    await picker.up();
    expect(picker.atRoot, isTrue);
  });
}
