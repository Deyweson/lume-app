/// Conta o tempo de leitura. A contagem para em segundo plano ([pause]) e
/// depois de [idleLimit] sem interação.
class ReadingTimer {
  ReadingTimer({DateTime Function()? clock, this.idleLimit = const Duration(minutes: 5)})
    : _now = clock ?? DateTime.now;

  final Duration idleLimit;
  final DateTime Function() _now;

  final _pending = <String, Duration>{};
  DateTime? _countedUntil;
  DateTime? _lastInteraction;

  bool get isRunning => _countedUntil != null;

  void start() {
    // Voltar ao app sem ter saído (ex.: fechar a barra de notificações) não perde o que ainda não foi somado.
    _advance();
    final now = _now();
    _countedUntil = now;
    _lastInteraction = now;
  }

  void interaction() {
    if (!isRunning) return;
    _advance();
    _lastInteraction = _now();
  }

  void pause() {
    _advance();
    _countedUntil = null;
  }

  /// Retira os segundos inteiros acumulados, separados por dia.
  Map<String, int> take() {
    _advance();
    final result = <String, int>{};
    for (final day in _pending.keys.toList()) {
      final seconds = _pending[day]!.inSeconds;
      if (seconds == 0) continue;
      result[day] = seconds;
      _pending[day] = _pending[day]! - Duration(seconds: seconds);
    }
    return result;
  }

  void _advance() {
    var from = _countedUntil;
    if (from == null) return;
    final now = _now();
    final deadline = _lastInteraction!.add(idleLimit);
    final until = now.isBefore(deadline) ? now : deadline;
    while (from!.isBefore(until)) {
      final midnight = DateTime(from.year, from.month, from.day + 1);
      final end = until.isBefore(midnight) ? until : midnight;
      final day = dayKey(from);
      _pending[day] = (_pending[day] ?? Duration.zero) + end.difference(from);
      from = end;
    }
    _countedUntil = now;
  }
}

String dayKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
