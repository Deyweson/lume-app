import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/reading/metrics.dart';
import '../../shared/book_cover.dart';
import '../../shared/lume_widgets.dart';
import '../../shared/responsive.dart';
import 'home_controller.dart';

class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  // Altura ocupada abaixo da capa: título (80), progresso, botão e espaçamentos.
  static const _belowCover = 210.0;
  static const _minCoverHeight = 225.0;
  static const _maxCoverHeight = 620.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        title: const Text('Início'),
        actions: [
          LumeIconButton(icon: Icons.settings_outlined, tooltip: 'Configurações', onPressed: controller.openSettings),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final metrics = controller.metrics.value;
          final book = controller.lastBook.value;
          // Lido aqui, dentro do Obx: dentro do LayoutBuilder a mudança não reconstruiria a tela.
          final featuredCover = controller.featuredCover.value;
          if (metrics == null) return const SizedBox.shrink();
          final wide = Responsive.isWideLandscape(context);
          final summary = _MetricsSummary(controller: controller, metrics: metrics);
          final libraryButton = SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: controller.openLibrary,
              icon: Icon(Icons.local_library_outlined, size: 20, color: scheme.secondary),
              label: const Text('Biblioteca'),
            ),
          );
          final bookSection = LayoutBuilder(
            builder: (context, box) {
              // A capa cresce com o espaço livre (descontando título, progresso e botão),
              // mantém a proporção 2:3 e nunca fica menor que a do celular.
              final byHeight = box.maxHeight - _belowCover;
              final byWidth = box.maxWidth * 0.85 * 1.5;
              final coverHeight = byHeight
                  .clamp(_minCoverHeight, _maxCoverHeight)
                  .clamp(0.0, byWidth.clamp(_minCoverHeight, _maxCoverHeight));
              final coverWidth = coverHeight * 2 / 3;
              final infoWidth = coverWidth < 220 ? 220.0 : coverWidth;
              return Center(
                child: SingleChildScrollView(
                  child: book == null
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 8,
                            children: [
                              Icon(Icons.menu_book_outlined, size: 48, color: scheme.outline),
                              Text('Sua próxima leitura', style: text.headlineMedium),
                              Text(
                                'Abra um livro da biblioteca e ele aparece aqui para você continuar de onde parou.',
                                textAlign: TextAlign.center,
                                style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 12,
                          children: [
                            // Segurar a capa ou o título abre os detalhes do livro.
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onLongPress: controller.openDetails,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 12,
                                children: [
                                  BookCover(
                                    book,
                                    width: coverWidth,
                                    height: coverHeight,
                                    featured: true,
                                    pathOverride: featuredCover,
                                  ),
                                  SizedBox(
                                    // Altura fixa: dois títulos de tamanhos diferentes não mexem no layout.
                                    height: 80,
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.start,
                                      spacing: 4,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            book.title,
                                            textAlign: TextAlign.center,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: text.headlineMedium?.copyWith(fontSize: 22, height: 1.15),
                                          ),
                                        ),
                                        Text(
                                          book.author,
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: infoWidth),
                              child: Column(
                                spacing: 4,
                                children: [
                                  LumeProgressBar(value: book.progress),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      LumeMono(percentLabel(book.progress)),
                                      if (book.currentPage != null && book.pageCount != null)
                                        Text('Pág. ${book.currentPage} de ${book.pageCount}', style: text.labelSmall),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: infoWidth),
                              child: SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  onPressed: controller.continueReading,
                                  child: const Text('Continuar'),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              );
            },
          );
          if (wide) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(32, 16, 32, 24),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 40,
                children: [
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [summary, const Spacer(), libraryButton],
                    ),
                  ),
                  Expanded(flex: 5, child: bookSection),
                ],
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              children: [
                summary,
                Expanded(child: bookSection),
                libraryButton,
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _MetricsSummary extends StatelessWidget {
  const _MetricsSummary({required this.controller, required this.metrics});

  final HomeController controller;
  final Metrics metrics;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final goal = controller.dailyMinutes.value;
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
      onTap: controller.openMetrics,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        spacing: 10,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const LumeLabel('Sua leitura'),
              Icon(Icons.chevron_right, size: 18, color: scheme.onSurfaceVariant),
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${metrics.streak} ${metrics.streak == 1 ? 'dia' : 'dias'}', style: text.labelLarge),
                        Text('Sequência', style: text.labelSmall),
                      ],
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
