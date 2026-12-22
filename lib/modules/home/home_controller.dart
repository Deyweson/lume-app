import 'dart:async';

import 'package:get/get.dart';

import '../../app/routes/app_pages.dart';
import '../../data/database/database.dart';
import '../../data/repositories/book_repository.dart';
import '../../services/library/featured_covers.dart';

class HomeController extends GetxController {
  HomeController(this._books, this._featured);

  final BookRepository _books;
  final FeaturedCovers _featured;

  /// Falso até a primeira consulta chegar, para não piscar o convite de "sem leitura".
  final loaded = false.obs;
  final lastBook = Rxn<Book>();

  /// Capa em alta do livro em destaque; null enquanto não fica pronta (vale a capa pequena).
  final featuredCover = Rxn<String>();
  String? _featuredFor;

  StreamSubscription<List<Book>>? _subscription;
  List<Book> _allBooks = const [];

  @override
  void onInit() {
    super.onInit();
    _subscription = _books.watchAll().listen((value) {
      _allBooks = value;
      _refresh();
    });
  }

  // Várias mudanças seguidas (varredura, páginas viradas) atualizam a tela uma vez só.
  Timer? _refreshTimer;

  void _refresh() {
    // A primeira vez é imediata, para a tela não abrir vazia.
    if (!loaded.value) return _refreshNow();
    _refreshTimer ??= Timer(const Duration(milliseconds: 300), () {
      _refreshTimer = null;
      _refreshNow();
    });
  }

  void _refreshNow() {
    Book? last;
    for (final book in _allBooks) {
      final opened = book.lastOpenedAt;
      if (opened == null || book.fileMissing) continue;
      if (last == null || opened.isAfter(last.lastOpenedAt!)) last = book;
    }
    lastBook.value = last;
    loaded.value = true;
    _loadFeaturedCover(last);
  }

  Future<void> _loadFeaturedCover(Book? book) async {
    // A capa entra na chave: um livro que ganha capa depois é tentado de novo.
    final key = book == null ? null : '${book.id}|${book.coverPath}';
    if (key == _featuredFor) return;
    _featuredFor = key;
    featuredCover.value = null;
    if (book == null) return;
    final path = await _featured.ensure(book);
    if (_featuredFor == key) featuredCover.value = path;
  }

  void continueReading() => Get.toNamed(Routes.reader, arguments: lastBook.value!.id);
  void openDetails() => Get.toNamed(Routes.bookDetails, arguments: lastBook.value!.id);

  @override
  void onClose() {
    _refreshTimer?.cancel();
    _subscription?.cancel();
    super.onClose();
  }
}
