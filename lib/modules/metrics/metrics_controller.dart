import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:get/get.dart';

import '../../app/routes/app_pages.dart';
import '../../data/database/database.dart';
import '../../data/repositories/book_repository.dart';
import '../../data/repositories/reading_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../services/reading/metrics.dart';
import '../library/library_controller.dart';

class MetricsController extends GetxController {
  MetricsController(this._books, this._reading, this._settings);

  final BookRepository _books;
  final ReadingRepository _reading;
  final SettingsRepository _settings;

  final metrics = Rxn<Metrics>();
  final period = ChartPeriod.day.obs;

  /// Mês mostrado quando o período é "Mês"; nulo é o mês atual.
  final selectedMonth = Rxn<DateTime>();
  final dailyMinutes = SettingsRepository.defaultDailyMinutes.obs;
  final annualBooks = SettingsRepository.defaultAnnualBooks.obs;
  final _subscriptions = <StreamSubscription<Object?>>[];
  List<Book>? _allBooks;
  List<ReadingSession>? _sessions;
  late final AppLifecycleListener _lifecycle;

  @override
  void onInit() {
    super.onInit();
    // "Hoje" muda com o app parado em segundo plano: ao voltar, refaz meta do dia, sequência e gráfico.
    _lifecycle = AppLifecycleListener(onResume: _refresh);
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
        annualBooks.value = int.tryParse(value['annualBooks'] ?? '') ?? SettingsRepository.defaultAnnualBooks;
      }),
    ]);
  }

  void _refresh() {
    final books = _allBooks;
    final sessions = _sessions;
    if (books == null || sessions == null) return;
    final value = Metrics(sessions: sessions, books: books, now: DateTime.now());
    // O mês escolhido pode deixar de existir (dados de leitura apagados): volta ao atual.
    final selected = selectedMonth.value;
    if (selected != null && !value.months().contains(selected)) selectedMonth.value = null;
    metrics.value = value;
  }

  DateTime get month => selectedMonth.value ?? DateTime(metrics.value!.now.year, metrics.value!.now.month);

  /// Move para o mês anterior (-1) ou seguinte (+1), dentro dos meses disponíveis.
  void shiftMonth(int delta) {
    final months = metrics.value!.months();
    final index = months.indexWhere((m) => m.year == month.year && m.month == month.month) - delta;
    if (index >= 0 && index < months.length) selectedMonth.value = months[index];
  }

  void openFinishedBooks() => Get.toNamed(Routes.finishedBooks);
  void openHistory() => Get.toNamed(Routes.history);

  /// Livros no histórico; lido dentro de um Obx, atualiza sozinho.
  int historyCount() => Get.find<LibraryController>().history.length;

  @override
  void onClose() {
    _lifecycle.dispose();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.onClose();
  }
}
