import 'dart:async';

import 'package:get/get.dart';

import '../../app/routes/app_pages.dart';
import '../../data/database/database.dart';
import '../../data/repositories/book_repository.dart';
import '../../data/repositories/file_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/reading_repository.dart';

/// Se o texto da busca aparece no título ou no autor.
bool bookMatches(Book book, String query) {
  final text = query.trim().toLowerCase();
  return text.isEmpty || book.title.toLowerCase().contains(text) || book.author.toLowerCase().contains(text);
}

class LibraryController extends GetxController {
  LibraryController(this._books, this._reading, this._files, this._settings);

  final BookRepository _books;
  final ReadingRepository _reading;
  final FileRepository _files;
  final SettingsRepository _settings;

  /// Pastas escolhidas nas Configurações e os arquivos de cada livro, para agrupar por pasta.
  final folders = <LibraryFolder>[].obs;
  final files = <BookFile>[].obs;

  final books = <Book>[].obs;
  final secondsByBook = <String, int>{}.obs;

  /// Texto da busca por título ou autor.
  final query = ''.obs;

  /// Filtro de status da estante; nulo mostra todos.
  final status = Rx<ReadingStatus?>(null);

  /// Marca ou desmarca o filtro (tocar de novo no mesmo chip limpa).
  void toggleStatus(ReadingStatus value) => status.value = status.value == value ? null : value;
  StreamSubscription<List<Book>>? _subscription;
  StreamSubscription<List<ReadingSession>>? _sessionsSubscription;
  StreamSubscription<Map<String, String>>? _foldersSubscription;
  StreamSubscription<List<BookFile>>? _filesSubscription;

  /// Livros com arquivo, em ordem alfabética.
  List<Book> get shelf =>
      books.where((b) => !b.fileMissing).toList()
        ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));

  /// Livros que estão dentro da pasta [uri], em ordem alfabética.
  List<Book> booksIn(String uri) {
    final ids = {
      for (final file in files)
        if (file.folderUri == uri) file.bookId,
    };
    return shelf.where((b) => ids.contains(b.id)).toList();
  }

  List<Book> get removed => books.where((b) => b.fileMissing).toList();

  bool _matches(Book book) => bookMatches(book, query.value);

  /// Estante e histórico depois da busca.
  List<Book> get foundShelf =>
      shelf.where((b) => _matches(b) && (status.value == null || b.status == status.value)).toList();

  /// Sem busca nem filtro: os 10 abertos mais recentes, mais todos os que saíram da estante
  /// (apagados ou de pasta removida). Buscando ou filtrando, mostra todos os que combinam.
  List<Book> get foundHistory {
    final searching = query.value.trim().isNotEmpty || status.value != null;
    var recent = 0;
    return [
      for (final book in history.where((b) => _matches(b) && (status.value == null || b.status == status.value)))
        if (searching || book.fileMissing || ++recent <= 10) book,
    ];
  }

  /// Livros já abertos e os que saíram da estante, do mais recente ao mais antigo.
  List<Book> get history =>
      books.where((b) => b.lastOpenedAt != null || b.fileMissing).toList()
        ..sort((a, b) => (b.lastOpenedAt ?? b.updatedAt).compareTo(a.lastOpenedAt ?? a.updatedAt));

  @override
  void onInit() {
    super.onInit();
    _foldersSubscription = _settings.watch().listen(
      (values) => folders.assignAll(SettingsRepository.foldersFrom(values)),
    );
    _filesSubscription = _files.watchAll().listen(files.assignAll);
    _subscription = _books.watchAll().listen(books.assignAll);
    _sessionsSubscription = _reading.watchSessions().listen((sessions) {
      final totals = <String, int>{};
      for (final session in sessions) {
        totals.update(session.bookId, (value) => value + session.seconds, ifAbsent: () => session.seconds);
      }
      secondsByBook.assignAll(totals);
    });
  }

  void open(Book book) => Get.toNamed(book.fileMissing ? Routes.bookDetails : Routes.reader, arguments: book.id);

  void details(Book book) => Get.toNamed(Routes.bookDetails, arguments: book.id);

  @override
  void onClose() {
    _subscription?.cancel();
    _sessionsSubscription?.cancel();
    _foldersSubscription?.cancel();
    _filesSubscription?.cancel();
    super.onClose();
  }
}
