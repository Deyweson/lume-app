import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_theme.dart';
import '../../data/database/database.dart';
import '../../services/reading/metrics.dart';
import '../../shared/book_cover.dart';
import '../../shared/lume_widgets.dart';
import '../../shared/responsive.dart';
import 'share_book_controller.dart';

class ShareBookPage extends GetView<ShareBookController> {
  const ShareBookPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        leadingWidth: 56,
        title: const Text('Compartilhar'),
        actions: [Padding(padding: const EdgeInsets.only(right: 16), child: LumeMono('PNG'))],
      ),
      body: SafeArea(
        child: Obx(() {
          final book = controller.book.value;
          if (book == null) return const Center(child: CircularProgressIndicator());
          final dark = controller.dark.value;
          return ListView(
            padding: Responsive.listPadding(context),
            children: [
              // Com fonte grande ou tela estreita, os botões descem para a linha de baixo.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  const LumeLabel('Prévia da imagem'),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      LumePill(label: 'Claro', selected: !dark, onTap: () => controller.dark.value = false),
                      LumePill(label: 'Noturno', selected: dark, onTap: () => controller.dark.value = true),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // O card tem tamanho fixo (a imagem sai igual em todo aparelho) e a
              // prévia o amplia para ocupar toda a largura disponível.
              SizedBox(
                width: double.infinity,
                child: FittedBox(
                  fit: BoxFit.fitWidth,
                  child: RepaintBoundary(
                    key: controller.cardKey,
                    child: ShareCard(book: book, seconds: controller.secondsRead.value, dark: dark),
                  ),
                ),
              ),
              if (controller.feedback.value case final message?) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: scheme.surfaceContainerLow,
                    shape: StadiumBorder(side: BorderSide(color: scheme.primary)),
                  ),
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: text.labelSmall?.copyWith(color: scheme.onSurface),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: controller.busy.value ? null : controller.share,
                icon: const Icon(Icons.share_outlined, size: 20),
                label: const Text('Compartilhar imagem'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: controller.busy.value ? null : controller.save,
                icon: Icon(Icons.download_outlined, size: 20, color: scheme.secondary),
                label: const Text('Salvar em PNG no aparelho'),
              ),
            ],
          );
        }),
      ),
    );
  }
}

/// Cartão que vira imagem. Tem tema e largura próprios para a imagem sair
/// igual em qualquer aparelho e tema do app.
class ShareCard extends StatelessWidget {
  const ShareCard({super.key, required this.book, required this.seconds, required this.dark});

  static const width = 360.0;

  final Book book;
  final int seconds;
  final bool dark;

  static String _date(DateTime? value) => value == null
      ? '—'
      : '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.forMode(dark ? AppThemeMode.dark : AppThemeMode.light);
    // Sem a escala de fonte do aparelho: a imagem sai igual e o cartão de largura fixa não estoura.
    return MediaQuery.withNoTextScaling(
      child: Theme(
        data: theme,
        child: Builder(
          builder: (context) {
            final text = theme.textTheme;
            final scheme = theme.colorScheme;
            final rating = book.rating;
            final review = book.review?.trim() ?? '';

            Widget box({required Widget child}) => Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: child,
            );

            return Container(
              width: width,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: scheme.primary, width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  Row(
                    spacing: 16,
                    children: [
                      BookCover(book, width: 80, height: 120),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [
                            Text(book.title, maxLines: 3, overflow: TextOverflow.ellipsis, style: text.headlineMedium),
                            Text(
                              book.author,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                            if (rating != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: [
                                    for (var star = 1; star <= 5; star++)
                                      Icon(
                                        star <= rating ? Icons.star : Icons.star_border,
                                        size: 18,
                                        color: star <= rating ? scheme.secondary : scheme.onSurfaceVariant,
                                      ),
                                    const SizedBox(width: 6),
                                    Text('$rating/5', style: AppTheme.mono(context)),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  box(
                    child: Column(
                      spacing: 8,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 2,
                              children: [
                                Text('Progresso', style: text.labelSmall),
                                Text('${percentLabel(book.progress)} lido', style: text.headlineSmall),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              spacing: 2,
                              children: [
                                Text('Horas lidas', style: text.labelSmall),
                                Text(formatDuration(seconds), style: text.headlineSmall),
                              ],
                            ),
                          ],
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: book.progress.clamp(0.0, 1.0),
                            minHeight: 6,
                            color: scheme.primary,
                            backgroundColor: scheme.surfaceContainerHighest,
                          ),
                        ),
                        Divider(color: scheme.outlineVariant.withValues(alpha: 0.6)),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Início: ${_date(book.startedOn)}', style: AppTheme.mono(context)),
                            Text('Última: ${_date(book.lastOpenedAt)}', style: AppTheme.mono(context)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (review.isNotEmpty)
                    box(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Text('RESENHA', style: text.labelSmall?.copyWith(letterSpacing: 1)),
                          Text(
                            '“$review”',
                            style: text.bodyLarge?.copyWith(fontSize: 14, height: 1.625, fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        spacing: 6,
                        children: [
                          Icon(Icons.auto_stories, size: 16, color: scheme.primary),
                          Text('Lume', style: text.titleMedium),
                        ],
                      ),
                      Text('Diário de leitura', style: text.labelSmall),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
