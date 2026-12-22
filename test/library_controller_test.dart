import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livro_app/data/database/database.dart';
import 'package:livro_app/data/repositories/book_repository.dart';
import 'package:livro_app/data/repositories/file_repository.dart';
import 'package:livro_app/data/repositories/reading_repository.dart';
import 'package:livro_app/data/repositories/settings_repository.dart';
import 'package:livro_app/modules/library/library_controller.dart';

void main() {
  test('estante em ordem, livros por pasta e histórico prontos depois da mudança', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final books = BookRepository(db);
    final files = FileRepository(db);
    final controller = LibraryController(books, ReadingRepository(db), files, SettingsRepository(db))..onInit();
    addTearDown(controller.onClose);

    Future<Book> add(String title, String folder) async {
      final book = await books.create(fingerprint: title, title: title, author: 'A', format: BookFormat.epub);
      await files.save(
        uri: '$folder/$title',
        bookId: book.id,
        relativePath: title,
        size: 1,
        modifiedAt: 1,
        folderUri: folder,
      );
      return book;
    }

    final zeta = await add('zeta', 'a');
    await add('Alfa', 'a');
    await add('beta', 'b');
    await books.markOpened(zeta.id);

    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(controller.shelf.map((b) => b.title), ['Alfa', 'beta', 'zeta']);
    expect(controller.booksIn('a').map((b) => b.title), ['Alfa', 'zeta']);
    expect(controller.booksIn('b').map((b) => b.title), ['beta']);
    expect(controller.booksIn('nao-existe'), isEmpty);
    expect(controller.history.map((b) => b.title), ['zeta']);

    controller.query.value = 'al';
    expect(controller.foundShelf.map((b) => b.title), ['Alfa']);

    await add('Água', 'b');
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    controller.query.value = 'agua';
    expect(controller.foundShelf.map((b) => b.title), ['Água']);
    expect(controller.shelf.map((b) => b.title), ['Água', 'Alfa', 'beta', 'zeta']);
  });
}
