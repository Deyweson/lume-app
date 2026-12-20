import 'dart:async';

import 'package:get/get.dart';

import '../../app/routes/app_pages.dart';
import '../../data/database/database.dart';
import '../../data/repositories/book_repository.dart';
import '../../data/repositories/reading_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../services/reading/metrics.dart';

class HomeController extends GetxController {
  HomeController(this._books, this._reading, this._settings);

  final BookRepository _books;
  final ReadingRepository _reading;
  final SettingsRepository _settings;

  final metrics = Rxn<Metrics>();
  final lastBook = Rxn<Book>();
  final dailyMinutes = SettingsRepository.defaultDailyMinutes.obs;

  final _subscriptions = <StreamSubscription<Object?>>[];
  List<Book>? _allBooks;
  List<ReadingSession>? _sessions;

  @override
  void onInit() {
    super.onInit();
    _subscriptions.addAll([
      _books.watchAll().listen((value) {
        _allBooks = value;
        _refresh();
      }),
      _reading.watchSessions().listen((value) {
        _sessions = value;
        _refresh();
      }),
      _settings.watch().listen((value) {
        dailyMinutes.value = int.tryParse(value['dailyMinutes'] ?? '') ?? SettingsRepository.defaultDailyMinutes;
      }),
    ]);
  }

  // Várias mudanças seguidas (varredura, páginas viradas) refazem as métricas uma vez só.
  Timer? _refreshTimer;

  void _refresh() {
    if (_refreshTimer != null) return;
    _refreshTimer = Timer(const Duration(milliseconds: 300), () {
      _refreshTimer = null;
      _refreshNow();
    });
  }

  void _refreshNow() {
    final books = _allBooks;
    final sessions = _sessions;
    if (books == null || sessions == null) return;
    metrics.value = Metrics(sessions: sessions, books: books, now: DateTime.now());
    final opened = books.where((b) => b.lastOpenedAt != null && !b.fileMissing).toList()
      ..sort((a, b) => b.lastOpenedAt!.compareTo(a.lastOpenedAt!));
    lastBook.value = opened.firstOrNull;
  }

  void continueReading() => Get.toNamed(Routes.reader, arguments: lastBook.value!.id);
  void openDetails() => Get.toNamed(Routes.bookDetails, arguments: lastBook.value!.id);
  void openLibrary() => Get.toNamed(Routes.library);
  void openMetrics() => Get.toNamed(Routes.metrics);
  void openSettings() => Get.toNamed(Routes.settings);

  @override
  void onClose() {
    _refreshTimer?.cancel();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.onClose();
  }
}
