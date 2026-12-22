import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/reading/metrics.dart';
import '../../shared/lume_widgets.dart';
import 'metrics_controller.dart';
import '../../shared/responsive.dart';

class MetricsPage extends GetView<MetricsController> {
  const MetricsPage({super.key});

  static const _periodLabels = {ChartPeriod.day: 'Dia', ChartPeriod.week: 'Semana', ChartPeriod.month: 'Mês'};
  static const _periodSubtitles = {
    ChartPeriod.day: 'Últimos 7 dias',
    ChartPeriod.week: 'Últimas 4 semanas',
    ChartPeriod.month: 'Últimos 6 meses',
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        title: const Text('Métricas'),
        actions: [
          Obx(
            () => Text('${formatDuration(controller.metrics.value?.totalSeconds ?? 0)} totais', style: text.labelSmall),
          ),
          const SizedBox(width: 20),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final metrics = controller.metrics.value;
          if (metrics == null) return const SizedBox.shrink();
          final period = controller.period.value;
          final isMonth = period == ChartPeriod.month;
          final month = isMonth ? controller.month : null;
          final bars = isMonth ? metrics.monthWeeks(month!) : metrics.chart(period);
          final highest = bars.fold(1, (value, bar) => max(value, bar.seconds));
          final sum = bars.fold(0, (value, bar) => value + bar.seconds);
          // Lidos aqui, dentro do Obx: dentro de _MetricsSummary a mudança de meta não redesenharia o resumo.
          final dailyGoal = controller.dailyMinutes.value;
          final annualGoal = controller.annualBooks.value;
          return ListView(
            padding: Responsive.listPadding(context, maxWidth: 840),
            children: [
              _MetricsSummary(metrics: metrics, goal: dailyGoal, annualGoal: annualGoal),
              const SizedBox(height: 32),
              _Spread(
                children: [
                  Text('Horas lidas', style: text.headlineSmall),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _PeriodTabs(
                      selected: period,
                      labels: _periodLabels,
                      onSelected: (value) => controller.period.value = value,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (isMonth) ...[
                _MonthPicker(
                  months: metrics.months(),
                  selected: month!,
                  onSelected: (value) => controller.selectedMonth.value = value,
                  onShift: controller.shiftMonth,
                ),
                const SizedBox(height: 16),
              ],
              LumeCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  spacing: 16,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(hoursLabel(sum), style: text.headlineMedium),
                        Flexible(
                          child: Text(
                            isMonth
                                ? '${monthLabel(month!)} · ${metrics.daysRead(month)} dias lidos'
                                : _periodSubtitles[period]!,
                            textAlign: TextAlign.end,
                            style: text.labelSmall?.copyWith(color: isMonth ? scheme.secondary : null),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      height: 160,
                      padding: const EdgeInsets.only(top: 16, bottom: 8),
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        spacing: 8,
                        children: [
                          for (var i = 0; i < bars.length; i++)
                            Expanded(
                              child: _Bar(
                                bar: bars[i],
                                fraction: bars[i].seconds / highest,
                                // Mês: destaca a semana mais lida; os demais: o período mais recente.
                                current: isMonth ? bars[i].seconds == highest && highest > 1 : i == bars.length - 1,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              _FinishedBooksButton(count: metrics.finished, onTap: controller.openFinishedBooks),
              const SizedBox(height: 8),
              _HistoryButton(count: controller.historyCount, onTap: controller.openHistory),
            ],
          );
        }),
      ),
    );
  }
}

/// Busca por mês específico: lista de meses e setas para o anterior/seguinte.
class _MonthPicker extends StatelessWidget {
  const _MonthPicker({required this.months, required this.selected, required this.onSelected, required this.onShift});

  final List<DateTime> months;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;
  final ValueChanged<int> onShift;

  bool _same(DateTime a, DateTime b) => a.year == b.year && a.month == b.month;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final index = months.indexWhere((m) => _same(m, selected));

    Widget arrow(IconData icon, String tip, bool enabled, int delta) => IconButton(
      tooltip: tip,
      onPressed: enabled ? () => onShift(delta) : null,
      icon: Icon(icon, size: 18),
      style: IconButton.styleFrom(
        backgroundColor: scheme.surfaceContainerLow,
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: scheme.outlineVariant),
        fixedSize: const Size(36, 36),
        minimumSize: const Size(36, 36),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );

    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: PopupMenuButton<DateTime>(
            tooltip: 'Buscar mês específico',
            onSelected: onSelected,
            constraints: const BoxConstraints(maxHeight: 320),
            itemBuilder: (context) => [
              for (final month in months)
                PopupMenuItem(
                  value: month,
                  child: Text(monthLabel(month), style: text.labelMedium?.copyWith(color: scheme.onSurface)),
                ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Row(
                spacing: 8,
                children: [
                  Icon(Icons.calendar_month_outlined, size: 18, color: scheme.secondary),
                  Expanded(
                    child: Text(monthLabel(selected), style: text.labelSmall?.copyWith(color: scheme.onSurface)),
                  ),
                  Icon(Icons.arrow_drop_down, size: 18, color: scheme.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
        // Lista do mais recente ao mais antigo: "anterior" avança no índice.
        arrow(Icons.chevron_left, 'Mês anterior', index < months.length - 1, -1),
        arrow(Icons.chevron_right, 'Próximo mês', index > 0, 1),
      ],
    );
  }
}

/// Seletor Dia / Semana / Mês: pílulas dentro de uma cápsula com contorno.
class _PeriodTabs extends StatelessWidget {
  const _PeriodTabs({required this.selected, required this.labels, required this.onSelected});

  final ChartPeriod selected;
  final Map<ChartPeriod, String> labels;
  final ValueChanged<ChartPeriod> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.labelSmall;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final entry in labels.entries)
            Semantics(
              button: true,
              selected: selected == entry.key,
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onSelected(entry.key),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: selected == entry.key ? scheme.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    entry.value,
                    style: style?.copyWith(color: selected == entry.key ? scheme.onPrimary : scheme.onSurfaceVariant),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.bar, required this.fraction, required this.current});

  final ChartBar bar;
  final double fraction;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final value = hoursLabel(bar.seconds);
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      spacing: 4,
      children: [
        // Com 7 barras em tela estreita, "59min" quebraria em duas linhas.
        FittedBox(fit: BoxFit.scaleDown, child: LumeMono(value)),
        Flexible(
          child: FractionallySizedBox(
            heightFactor: max(fraction, 0.03),
            child: Container(
              decoration: BoxDecoration(
                color: current ? scheme.secondary : scheme.primary,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ),
          ),
        ),
        Text(bar.label, maxLines: 1, overflow: TextOverflow.fade, softWrap: false, style: text.labelSmall),
      ],
    );
  }
}

/// Botão principal no fim da tela: abre a lista de livros concluídos.
class _FinishedBooksButton extends StatelessWidget {
  const _FinishedBooksButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Material(
      color: scheme.primary,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.auto_stories_outlined, size: 20, color: scheme.onPrimary),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Ver livros lidos', style: text.labelLarge?.copyWith(color: scheme.onPrimary)),
              ),
              LumeMono('$count', color: scheme.onPrimary),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, size: 18, color: scheme.onPrimary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botão secundário: abre o histórico de leitura.
class _HistoryButton extends StatelessWidget {
  const _HistoryButton({required this.count, required this.onTap});

  final int Function() count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Material(
      color: scheme.surfaceContainerLow,
      shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.history, size: 20, color: scheme.secondary),
              const SizedBox(width: 8),
              Expanded(child: Text('Ver histórico de leitura', style: text.labelLarge)),
              Obx(() => LumeMono('${count()}', color: scheme.onSurfaceVariant)),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, size: 18, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// Uma ponta de cada lado; se não couber (tela estreita ou fonte grande), o segundo desce.
class _Spread extends StatelessWidget {
  const _Spread({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: children,
    ),
  );
}

/// Resumo do topo: contagens, meta do dia e sequência.
class _MetricsSummary extends StatelessWidget {
  const _MetricsSummary({required this.metrics, required this.goal, required this.annualGoal});

  final Metrics metrics;
  final int goal;
  final int annualGoal;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final minutes = metrics.todaySeconds ~/ 60;

    Widget stat(String value, String label) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 0,
        children: [
          Text(value, style: text.headlineSmall?.copyWith(height: 1.1)),
          Text(label, style: text.labelSmall?.copyWith(height: 1.2)),
        ],
      ),
    );

    return LumeCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        spacing: 10,
        children: [
          _Spread(
            children: [
              const LumeLabel('Sua leitura'),
              LumeMono('${metrics.finishedThisYear}/$annualGoal livros no ano', color: scheme.secondary),
            ],
          ),
          Row(
            spacing: 8,
            children: [
              stat('${metrics.reading}', 'Em leitura'),
              stat('${metrics.finished}', 'Concluídos'),
              stat(formatDuration(metrics.totalSeconds), 'Horas lidas'),
            ],
          ),
          const Divider(),
          Row(
            spacing: 16,
            children: [
              Expanded(
                child: Column(
                  spacing: 4,
                  children: [
                    _Spread(
                      children: [
                        Text('Meta do dia', style: text.labelSmall),
                        Text('$minutes/$goal min', style: text.labelSmall?.copyWith(color: scheme.onSurface)),
                      ],
                    ),
                    LumeProgressBar(value: goal == 0 ? 0 : minutes / goal),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: 8,
                  children: [
                    Icon(Icons.local_fire_department, size: 18, color: scheme.secondary),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${metrics.streak} ${metrics.streak == 1 ? 'dia' : 'dias'}', style: text.labelLarge),
                          Text('Sequência', style: text.labelSmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
