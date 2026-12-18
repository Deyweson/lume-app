import 'dart:async';

import 'package:get/get.dart';

import '../../app/routes/app_pages.dart';
import '../../data/database/database.dart';
import '../../data/repositories/book_repository.dart';
import '../../data/repositories/reading_repository.dart';

/// Livros com status "Concluído", do mais recente ao mais antigo.
class FinishedBooksController extends GetxController {
  FinishedBooksController(this._books, this._reading);

  final BookRepository _books;
  final ReadingRepository _reading;

  final books = <Book>[].obs;
  final secondsByBook = <String, int>{}.obs;
  final _subscriptions = <StreamSubscription<Object?>>[];

  /// Texto da busca (título ou autor) e filtro de nota; nulo mostra todas.
  final query = ''.obs;
  final stars = RxnInt();

  /// Livros que passam pela busca e pelo filtro de estrelas.
  List<Book> get visible {
    final text = query.value.trim().toLowerCase();
    return books
        .where((b) => stars.value == null || b.rating == stars.value)
        .where((b) => text.isEmpty || b.title.toLowerCase().contains(text) || b.author.toLowerCase().contains(text))
        .toList();
  }

  static DateTime _finishedOn(Book book) => book.finishedOn ?? book.updatedAt;

  @override
  void onInit() {
    super.onInit();
    _subscriptions.addAll([
      _books.watchAll().listen((all) {
        books.assignAll(
          all.where((b) => b.status == ReadingStatus.finished).toList()
            ..sort((a, b) => _finishedOn(b).compareTo(_finishedOn(a))),
        );
      }),
      _reading.watchSessions().listen((sessions) {
        final totals = <String, int>{};
        for (final session in sessions) {
          totals.update(session.bookId, (value) => value + session.seconds, ifAbsent: () => session.seconds);
        }
        secondsByBook.assignAll(totals);
      }),
    ]);
  }

  void details(Book book) => Get.toNamed(Routes.bookDetails, arguments: book.id);

  @override
  void onClose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.onClose();
  }
}
