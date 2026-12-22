import 'package:flutter_test/flutter_test.dart';
import 'package:livro_app/data/database/database.dart';
import 'package:livro_app/services/reading/metrics.dart';
import 'package:livro_app/services/reading/reading_timer.dart';

void main() {
  late DateTime now;
  ReadingTimer timer() => ReadingTimer(clock: () => now)..start();
  void wait(Duration duration) => now = now.add(duration);

  setUp(() => now = DateTime(2026, 12, 16, 10));

  group('contador de tempo', () {
    test('conta enquanto há interação', () {
      final t = timer();
      wait(const Duration(minutes: 4));
      t.interaction();
      wait(const Duration(minutes: 4));
      expect(t.take(), {'2026-12-16': 480});
    });

    test('para após 5 minutos sem interação e volta ao tocar', () {
      final t = timer();
      wait(const Duration(hours: 1));
      expect(t.take(), {'2026-12-16': 300});
      t.interaction();
      wait(const Duration(minutes: 1));
      expect(t.take(), {'2026-12-16': 60});
    });

    test('não conta em segundo plano', () {
      final t = timer();
      wait(const Duration(minutes: 1));
      t.pause();
      wait(const Duration(minutes: 30));
      t.interaction();
      expect(t.take(), {'2026-12-16': 60});
      t.start();
      wait(const Duration(seconds: 10));
      expect(t.take(), {'2026-12-16': 10});
    });

    test('reiniciar sem pausa mantém o tempo já passado', () {
      final t = timer();
      wait(const Duration(minutes: 1));
      t.start();
      wait(const Duration(seconds: 10));
      expect(t.take(), {'2026-12-16': 70});
    });

    test('divide o tempo na virada do dia', () {
      now = DateTime(2026, 12, 16, 23, 59);
      final t = timer();
      wait(const Duration(minutes: 3));
      expect(t.take(), {'2026-12-16': 60, '2026-12-17': 120});
    });
  });

  group('métricas', () {
    ReadingSession session(String day, int seconds) =>
        ReadingSession(id: day, bookId: 'b', day: day, startedAt: now, seconds: seconds);

    test('sequência não quebra antes de o dia terminar', () {
      final metrics = Metrics(
        sessions: [session('2026-12-14', 600), session('2026-12-15', 600), session('2026-12-12', 600)],
        books: [],
        now: now,
      );
      expect(metrics.streak, 2);
      expect(metrics.todaySeconds, 0);
      expect(metrics.totalSeconds, 1800);
    });

    test('semanas do mês, dias lidos e meses disponíveis', () {
      final metrics = Metrics(
        sessions: [
          session('2026-11-03', 600),
          session('2026-11-09', 1200),
          session('2026-11-10', 60),
          session('2026-11-30', 300),
          session('2026-03-02', 10),
        ],
        books: [],
        now: now,
      );
      final november = DateTime(2026, 11);
      expect(metrics.monthWeeks(november).map((b) => b.label).toList(), ['Sem 1', 'Sem 2', 'Sem 3', 'Sem 4']);
      expect(metrics.monthWeeks(november).map((b) => b.seconds).toList(), [600, 1260, 0, 300]);
      expect(metrics.daysRead(november), 4);
      expect(metrics.daysRead(DateTime(2026, 12)), 0);

      final months = metrics.months();
      expect(months.first, DateTime(2026, 12));
      expect(months.last, DateTime(2026, 3));
      expect(Metrics(sessions: [], books: [], now: now).months().length, 6);
    });

    test('gráfico por dia, semana e mês', () {
      final metrics = Metrics(sessions: [session('2026-12-16', 100), session('2026-11-10', 50)], books: [], now: now);
      expect(metrics.chart(ChartPeriod.day).last.label, 'Qua');
      expect(metrics.chart(ChartPeriod.day).last.seconds, 100);
      expect(metrics.chart(ChartPeriod.week).last.seconds, 100);
      expect(metrics.chart(ChartPeriod.month).map((b) => b.seconds).toList(), [0, 0, 0, 0, 50, 100]);
    });
  });
}
