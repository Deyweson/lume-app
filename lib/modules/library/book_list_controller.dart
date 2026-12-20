import 'package:get/get.dart';

import '../../data/database/database.dart';
import 'library_controller.dart';

/// Lista completa de livros em ordem alfabética: a estante inteira ou uma pasta, com busca e filtro de status.
class BookListController extends GetxController {
  BookListController(this.library, {this.folderUri, this.title});

  final LibraryController library;

  /// Nulo mostra todos os livros.
  final String? folderUri;
  final String? title;

  final query = ''.obs;
  final status = Rx<ReadingStatus?>(null);

  List<Book> get all => folderUri == null ? library.shelf : library.booksIn(folderUri!);

  List<Book> get found => [
    for (final book in all)
      if (bookMatches(book, query.value) && (status.value == null || book.status == status.value)) book,
  ];
}

/// Todo o histórico, dos mais recentes aos mais antigos, com busca.
class HistoryController extends GetxController {
  HistoryController(this.library);

  final LibraryController library;
  final query = ''.obs;
  final status = Rx<ReadingStatus?>(null);

  List<Book> get found => [
    for (final book in library.history)
      if (bookMatches(book, query.value) && (status.value == null || book.status == status.value)) book,
  ];
}
