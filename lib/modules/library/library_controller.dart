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

/// Dados da biblioteca prontos para as telas: listas ordenadas e agrupadas uma vez a cada mudança.
/// Vive o app inteiro, então abrir a Biblioteca não espera consulta nem ordenação.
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

  /// Livros com arquivo, em ordem alfabética.
  final shelf = <Book>[].obs;

  /// Livros já abertos e os que saíram da estante, do mais recente ao mais antigo.
  final history = <Book>[].obs;

  /// Livros de cada pasta (pela pasta de origem do arquivo), em ordem alfabética.
  final folderBooks = <String, List<Book>>{}.obs;

  /// Texto da busca por título ou autor.
  final query = ''.obs;

  /// Filtro de status da estante; nulo mostra todos.
  final status = Rx<ReadingStatus?>(null);

  /// Marca ou desmarca o filtro (tocar de novo no mesmo chip limpa).
  void toggleStatus(ReadingStatus value) => status.value = status.value == value ? null : value;

  /// Ao abrir a Biblioteca a busca começa vazia.
  void resetFilters() {
    query.value = '';
    status.value = null;
  }

  StreamSubscription<List<Book>>? _subscription;
  StreamSubscription<List<ReadingSession>>? _sessionsSubscription;
  StreamSubscription<Map<String, String>>? _foldersSubscription;
  StreamSubscription<List<BookFile>>? _filesSubscription;

  /// Livros que estão dentro da pasta [uri], em ordem alfabética.
  List<Book> booksIn(String uri) => folderBooks[uri] ?? const [];

  bool _matches(Book book) => bookMatches(book, query.value);

  /// Estante depois da busca e do filtro.
  List<Book> get foundShelf => [
    for (final book in shelf)
      if (_matches(book) && (status.value == null || book.status == status.value)) book,
  ];

  /// Sem busca nem filtro: os 10 abertos mais recentes, mais todos os que saíram da estante
  /// (apagados ou de pasta removida). Buscando ou filtrando, mostra todos os que combinam.
  List<Book> get foundHistory {
    final searching = query.value.trim().isNotEmpty || status.value != null;
    var recent = 0;
    return [
      for (final book in history)
        if (_matches(book) && (status.value == null || book.status == status.value))
          if (searching || book.fileMissing || ++recent <= 10) book,
    ];
  }

  void _rebuildLists() {
    final sorted = <Book>[];
    final opened = <Book>[];
    for (final book in books) {
      if (!book.fileMissing) sorted.add(book);
      if (book.lastOpenedAt != null || book.fileMissing) opened.add(book);
    }
    sorted.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    opened.sort((a, b) => (b.lastOpenedAt ?? b.updatedAt).compareTo(a.lastOpenedAt ?? a.updatedAt));

    final folderOf = <String, Set<String>>{};
    for (final file in files) {
      final folder = file.folderUri;
      if (folder != null) (folderOf[folder] ??= {}).add(file.bookId);
    }
    shelf.assignAll(sorted);
    history.assignAll(opened);
    folderBooks.assignAll({
      for (final MapEntry(key: uri, value: ids) in folderOf.entries)
        uri: [
          for (final b in sorted)
            if (ids.contains(b.id)) b,
        ],
    });
  }

  // Durante a varredura chega um aviso por livro novo; junta os avisos para refazer as listas poucas vezes.
  Timer? _pending;
  DateTime _lastBuild = DateTime.fromMillisecondsSinceEpoch(0);

  void _scheduleRebuild() {
    if (_pending != null) return;
    const gap = Duration(milliseconds: 400);
    final wait = gap - DateTime.now().difference(_lastBuild);
    void build() {
      _pending = null;
      _lastBuild = DateTime.now();
      _rebuildLists();
    }

    if (wait <= Duration.zero) {
      build();
    } else {
      _pending = Timer(wait, build);
    }
  }

  @override
  void onInit() {
    super.onInit();
    _foldersSubscription = _settings.watch().listen(
      (values) => folders.assignAll(SettingsRepository.foldersFrom(values)),
    );
    _filesSubscription = _files.watchAll().listen((value) {
      files.assignAll(value);
      _scheduleRebuild();
    });
    _subscription = _books.watchAll().listen((value) {
      books.assignAll(value);
      _scheduleRebuild();
    });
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
    _pending?.cancel();
    _subscription?.cancel();
    _sessionsSubscription?.cancel();
    _foldersSubscription?.cancel();
    _filesSubscription?.cancel();
    super.onClose();
  }
}
