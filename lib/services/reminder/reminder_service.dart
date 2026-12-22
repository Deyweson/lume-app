import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../data/repositories/reading_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../reading/reading_timer.dart';

/// Lembrete de meta diária: agenda um aviso por dia, nos próximos [_horizonDays] dias,
/// e pula o de hoje quando a meta já foi batida. Reagenda sempre que o lembrete, a meta
/// ou o tempo lido mudam, e a cada abertura do app (que renova a janela de dias).
class ReminderService {
  ReminderService(this._settings, this._reading);

  static const _horizonDays = 14;
  static const _channelId = 'daily_goal';

  final SettingsRepository _settings;
  final ReadingRepository _reading;
  final _plugin = FlutterLocalNotificationsPlugin();

  StreamSubscription<Object?>? _settingsSub;
  StreamSubscription<Object?>? _sessionsSub;
  Map<String, String> _values = const {};
  Timer? _debounce;

  /// Um agendamento por vez: dois juntos poderiam reagendar avisos que o mais novo cancelou.
  Future<void> _queue = Future.value();

  /// Resumo do que está agendado; nulo até o primeiro agendamento dar certo.
  String? _scheduled;

  Future<void> start() async {
    try {
      tz_data.initializeTimeZones();
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
      await _plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      );
    } catch (error) {
      debugPrint('Lembrete indisponível: $error');
      return;
    }
    _settingsSub = _settings.watch().listen((values) {
      _values = values;
      _scheduleSync();
    });
    _sessionsSub = _reading.watchSessions().listen((_) => _scheduleSync());
  }

  void _scheduleSync() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 1), () => _queue = _queue.then((_) => _sync()));
  }

  Future<void> _sync() async {
    try {
      final reminder = ReminderSettings.from(_values);
      final active = reminder.enabled && reminder.days.isNotEmpty;
      final today = dayKey(DateTime.now());
      final goalSeconds = (int.tryParse(_values['dailyMinutes'] ?? '') ?? SettingsRepository.defaultDailyMinutes) * 60;
      final goalReached = active && await _reading.secondsOn(today) >= goalSeconds;

      // Durante a leitura o tempo é salvo a cada 15 s: só reagenda quando o resultado muda.
      final plan = active ? '$today ${reminder.timeLabel} ${reminder.days} $goalReached' : 'desligado';
      if (plan == _scheduled) return;
      _scheduled = null;
      await _plugin.cancelAllPendingNotifications();
      if (!active) {
        _scheduled = plan;
        return;
      }

      final now = tz.TZDateTime.now(tz.local);
      for (var offset = 0; offset < _horizonDays; offset++) {
        final date = tz.TZDateTime(tz.local, now.year, now.month, now.day + offset, reminder.hour, reminder.minute);
        if (!date.isAfter(now)) continue;
        if (offset == 0 && goalReached) continue;
        // DateTime.weekday: segunda = 1 ... domingo = 7; no app, domingo = 0.
        if (!reminder.days.contains(date.weekday % 7)) continue;
        await _plugin.zonedSchedule(
          id: offset,
          scheduledDate: date,
          title: 'Hora de ler',
          body: 'Falta pouco para bater sua meta de hoje. Que tal abrir seu livro?',
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              'Lembrete de meta diária',
              channelDescription: 'Aviso para manter a sequência de leitura',
              importance: Importance.defaultImportance,
              priority: Priority.defaultPriority,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
      _scheduled = plan;
    } catch (error) {
      debugPrint('Não foi possível agendar o lembrete: $error');
    }
  }

  void dispose() {
    _debounce?.cancel();
    _settingsSub?.cancel();
    _sessionsSub?.cancel();
  }
}
