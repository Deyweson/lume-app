import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../shared/ad_banner.dart';

import '../../app/theme/app_theme.dart';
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

    Widget goal(String title, String subtitle, String value, VoidCallback less, VoidCallback more, String name) =>
        LumeCard(
          child: Row(
            spacing: 16,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(title, style: text.titleMedium),
                    Text(subtitle, style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  _StepButton(icon: Icons.remove, tooltip: 'Reduzir meta $name', onPressed: less),
                  SizedBox(
                    width: 52,
                    child: Text(
                      value,
                      textAlign: TextAlign.center,
                      style: AppTheme.mono(context, color: scheme.onSurface),
                    ),
                  ),
                  _StepButton(icon: Icons.add, tooltip: 'Aumentar meta $name', onPressed: more),
                ],
              ),
            ],
          ),
        );

    return Scaffold(
      bottomNavigationBar: const AdBanner(),
      appBar: AppBar(
        leading: const BackButton(),
        leadingWidth: 56,
        title: const Text('Suas leituras'),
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
          final dailyGoal = goal(
            'Meta diária',
            'Tempo mínimo de leitura por dia',
            '${controller.dailyMinutes.value} min',
            () => controller.changeDaily(-5),
            () => controller.changeDaily(5),
            'diária',
          );
          final annualGoal = goal(
            'Meta anual',
            'Livros concluídos em ${metrics.now.year}',
            '${controller.annualBooks.value} liv.',
            () => controller.changeAnnual(-1),
            () => controller.changeAnnual(1),
            'anual',
          );
          return ListView(
            padding: Responsive.listPadding(context, maxWidth: 840),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Horas lidas', style: text.headlineSmall),
                  _PeriodTabs(
                    selected: period,
                    labels: _periodLabels,
                    onSelected: (value) => controller.period.value = value,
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
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Metas editáveis', style: text.headlineSmall),
                  Text('Ajuste diário e anual', style: text.labelSmall),
                ],
              ),
              const SizedBox(height: 16),
              if (Responsive.isTablet(context))
                // Em telas maiores as duas metas ficam lado a lado, com a mesma altura.
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      Expanded(child: dailyGoal),
                      Expanded(child: annualGoal),
                    ],
                  ),
                )
              else ...[
                dailyGoal,
                const SizedBox(height: 16),
                annualGoal,
              ],
              const SizedBox(height: 32),
              _FinishedBooksButton(count: metrics.finished, onTap: controller.openFinishedBooks),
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
        LumeMono(value),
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

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      style: IconButton.styleFrom(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: scheme.outlineVariant),
        fixedSize: const Size(32, 32),
        minimumSize: const Size(32, 32),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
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
