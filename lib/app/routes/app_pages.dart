import 'package:get/get.dart';

import '../../modules/book_details/book_details_binding.dart';
import '../../modules/book_details/book_details_page.dart';
import '../../modules/finished_books/finished_books_binding.dart';
import '../../modules/finished_books/finished_books_page.dart';
import '../../modules/folder_picker/folder_picker_binding.dart';
import '../../modules/folder_picker/folder_picker_page.dart';
import '../../modules/library/book_list_page.dart';
import '../../modules/library/library_binding.dart';
import '../../modules/licenses/license_text_page.dart';
import '../../modules/licenses/licenses_binding.dart';
import '../../modules/licenses/licenses_page.dart';
import '../../modules/reader/reader_binding.dart';
import '../../modules/reader/reader_page.dart';
import '../../modules/shell/shell_binding.dart';
import '../../modules/shell/shell_page.dart';
import '../../modules/share_book/share_book_binding.dart';
import '../../modules/share_book/share_book_page.dart';

abstract class Routes {
  static const home = '/';
  static const books = '/livros';
  static const history = '/historico';
  static const reader = '/leitor';
  static const bookDetails = '/livro';
  static const folderPicker = '/pastas';
  static const shareBook = '/compartilhar';
  static const finishedBooks = '/livros-lidos';
  static const licenses = '/licencas';
  static const licenseText = '/licencas/texto';
}

abstract class AppPages {
  static final pages = [
    GetPage(name: Routes.home, page: () => const ShellPage(), binding: ShellBinding()),
    GetPage(name: Routes.books, page: () => const BookListPage(), binding: BookListBinding()),
    GetPage(name: Routes.history, page: () => const HistoryPage(), binding: HistoryBinding()),
    GetPage(name: Routes.reader, page: () => const ReaderPage(), binding: ReaderBinding()),
    GetPage(name: Routes.bookDetails, page: () => const BookDetailsPage(), binding: BookDetailsBinding()),
    GetPage(name: Routes.shareBook, page: () => const ShareBookPage(), binding: ShareBookBinding()),
    GetPage(name: Routes.finishedBooks, page: () => const FinishedBooksPage(), binding: FinishedBooksBinding()),
    GetPage(name: Routes.licenses, page: () => const LicensesPage(), binding: LicensesBinding()),
    GetPage(name: Routes.licenseText, page: () => const LicenseTextPage()),
    GetPage(name: Routes.folderPicker, page: () => const FolderPickerPage(), binding: FolderPickerBinding()),
  ];
}
