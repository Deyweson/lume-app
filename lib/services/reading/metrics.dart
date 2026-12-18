import '../../data/database/database.dart';
import 'reading_timer.dart';

enum ChartPeriod { day, week, month }

class ChartBar {
  const ChartBar(this.label, this.seconds);
  final String label;
  final int seconds;
}

const monthNames = [
  'Janeiro',
  'Fevereiro',
  'Março',
  'Abril',
  'Maio',
  'Junho',
  'Julho',
  'Agosto',
  'Setembro',
  'Outubro',
  'Novembro',
  'Dezembro',
];

/// "Novembro de 2026".
String monthLabel(DateTime month) => '${monthNames[month.month - 1]} de ${month.year}';

class Metrics {
  Metrics({required List<ReadingSession> sessions, required this.books, required this.now}) {
    for (final session in sessions) {
      secondsByDay.update(session.day, (value) => value + session.seconds, ifAbsent: () => session.seconds);
      secondsByBook.update(session.bookId, (value) => value + session.seconds, ifAbsent: () => session.seconds);
    }
  }

  /// Segundos mínimos para um dia contar na sequência.
  static const streakThreshold = 60;

  final List<Book> books;
  final DateTime now;
  final secondsByDay = <String, int>{};
  final secondsByBook = <String, int>{};

  int get totalSeconds => secondsByDay.values.fold(0, (a, b) => a + b);
  int get todaySeconds => secondsByDay[dayKey(now)] ?? 0;
  int get reading => books.where((b) => b.status == ReadingStatus.reading).length;
  int get finished => books.where((b) => b.status == ReadingStatus.finished).length;
  int get finishedThisYear =>
      books.where((b) => b.status == ReadingStatus.finished && b.finishedOn?.year == now.year).length;

  /// Dias seguidos com leitura. Um dia de hoje ainda sem leitura não quebra
  /// a sequência.
  int get streak {
    bool read(DateTime day) => (secondsByDay[dayKey(day)] ?? 0) >= streakThreshold;
    DateTime back(int days) => DateTime(now.year, now.month, now.day - days);

    var offset = read(back(0)) ? 0 : 1;
    var count = 0;
    while (read(back(offset++))) {
      count++;
    }
    return count;
  }

  /// Últimos 7 dias, 4 semanas ou 6 meses, do mais antigo ao atual.
  List<ChartBar> chart(ChartPeriod period) {
    const weekdays = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
    const months = ['Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun', 'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez'];

    int sum(DateTime start, DateTime end) {
      var total = 0;
      for (var day = start; day.isBefore(end); day = DateTime(day.year, day.month, day.day + 1)) {
        total += secondsByDay[dayKey(day)] ?? 0;
      }
      return total;
    }

    DateTime day(int offset) => DateTime(now.year, now.month, now.day + offset);

    switch (period) {
      case ChartPeriod.day:
        return [for (var i = 6; i >= 0; i--) ChartBar(weekdays[day(-i).weekday - 1], sum(day(-i), day(1 - i)))];
      case ChartPeriod.week:
        final monday = 1 - now.weekday;
        return [
          for (var i = 3; i >= 0; i--)
            ChartBar(
              '${day(monday - 7 * i).day}/${day(monday - 7 * i).month}',
              sum(day(monday - 7 * i), day(monday - 7 * i + 7)),
            ),
        ];
      case ChartPeriod.month:
        return [
          for (var i = 5; i >= 0; i--)
            ChartBar(
              months[DateTime(now.year, now.month - i).month - 1],
              sum(DateTime(now.year, now.month - i), DateTime(now.year, now.month - i + 1)),
            ),
        ];
    }
  }

  /// Meses disponíveis para consulta, do mais recente ao mais antigo: do mês
  /// atual até o da primeira leitura, com no mínimo [minimum] meses.
  List<DateTime> months({int minimum = 6}) {
    var first = DateTime(now.year, now.month - (minimum - 1));
    for (final key in secondsByDay.keys) {
      final day = DateTime.tryParse(key);
      if (day != null && day.isBefore(first)) first = DateTime(day.year, day.month);
    }
    return [
      for (
        var month = DateTime(now.year, now.month);
        !month.isBefore(first);
        month = DateTime(month.year, month.month - 1)
      )
        month,
    ];
  }

  /// Segundos lidos em cada semana do mês: dias 1–7, 8–14, 15–21 e 22 até o fim.
  List<ChartBar> monthWeeks(DateTime month) {
    final last = DateTime(month.year, month.month + 1, 0).day;
    final ranges = [(1, 7), (8, 14), (15, 21), (22, last)];
    return [
      for (var i = 0; i < ranges.length; i++)
        ChartBar(
          'Sem ${i + 1}',
          [
            for (var d = ranges[i].$1; d <= ranges[i].$2; d++)
              secondsByDay[dayKey(DateTime(month.year, month.month, d))] ?? 0,
          ].fold(0, (a, b) => a + b),
        ),
    ];
  }

  /// Quantos dias do mês tiveram leitura.
  int daysRead(DateTime month) {
    final last = DateTime(month.year, month.month + 1, 0).day;
    return [
      for (var d = 1; d <= last; d++)
        if ((secondsByDay[dayKey(DateTime(month.year, month.month, d))] ?? 0) > 0) d,
    ].length;
  }
}

String formatDuration(int seconds) {
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  if (hours == 0) return '${minutes}min';
  return minutes == 0 ? '${hours}h' : '${hours}h${minutes.toString().padLeft(2, '0')}';
}

/// Minutos abaixo de 1h ("4min"); a partir daí horas com uma casa decimal e
/// vírgula ("4,2h"). Vazio vira "0".
String hoursLabel(int seconds) {
  if (seconds <= 0) return '0';
  if (seconds < 3600) return '${(seconds / 60).round().clamp(1, 59)}min';
  return '${(seconds / 3600).toStringAsFixed(1).replaceAll('.', ',')}h';
}
