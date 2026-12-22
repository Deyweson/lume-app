import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/database/database.dart';
import '../../data/repositories/book_repository.dart';
import '../../services/reading/metrics.dart';
import '../../shared/book_cover.dart';
import '../../shared/lume_widgets.dart';
import 'book_details_controller.dart';
import '../../shared/responsive.dart';

class BookDetailsPage extends GetView<BookDetailsController> {
  const BookDetailsPage({super.key});

  static const _statuses = [
    ReadingStatus.reading,
    ReadingStatus.finished,
    ReadingStatus.wantToRead,
    ReadingStatus.none,
  ];

  /// Resenha no Stitch: Crimson Pro 14 com entrelinha folgada (leading-relaxed).
  static TextStyle _review(TextTheme text) => text.bodyLarge!.copyWith(fontSize: 14, height: 1.625);

  static String _date(DateTime? value) => value == null
      ? '—'
      : '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  Future<void> _pick(BuildContext context, DateTime? current, Future<void> Function(DateTime?) onPicked) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (picked != null) await onPicked(picked);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    Widget field(String label, Widget value, {VoidCallback? onTap}) => Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(label, style: text.labelSmall),
            value,
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        leadingWidth: 56,
        title: const Text('Detalhes do livro'),
        actions: [
          IconButton(
            tooltip: 'Compartilhar leitura',
            icon: const Icon(Icons.share_outlined, size: 22),
            onPressed: controller.share,
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final book = controller.book.value;
          if (book == null) return const Center(child: CircularProgressIndicator());
          final rating = controller.rating.value ?? 0;
          final lastRead = book.lastOpenedAt;
          return ListView(
            padding: Responsive.listPadding(context),
            children: [
              Row(
                spacing: 20,
                children: [
                  BookCover(book, width: 112, height: 168, featured: true),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [
                            Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.headlineMedium),
                            Text(
                              '${book.author} · ${book.format.name.toUpperCase()}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                            if (book.fileMissing)
                              Text('Arquivo apagado', style: text.labelSmall?.copyWith(color: scheme.error)),
                          ],
                        ),
                        Row(
                          children: [
                            for (var star = 1; star <= 5; star++)
                              InkWell(
                                onTap: () => controller.rate(star),
                                child: Tooltip(
                                  message: star == 1 ? '1 estrela' : '$star estrelas',
                                  child: Icon(
                                    star <= rating ? Icons.star : Icons.star_border,
                                    size: 22,
                                    color: star <= rating ? scheme.secondary : scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            const SizedBox(width: 8),
                            LumeMono('$rating/5'),
                          ],
                        ),
                        if (!book.fileMissing)
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: controller.continueReading,
                              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 10)),
                              child: const Text('Continuar'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: _MetaButton(
                      icon: Icons.edit_outlined,
                      label: 'Renomear livro',
                      onTap: () => controller.openMeta(focusAuthor: false),
                    ),
                  ),
                  Expanded(
                    child: _MetaButton(
                      icon: Icons.person_add_alt_outlined,
                      label: 'Adicionar autor',
                      onTap: () => controller.openMeta(focusAuthor: true),
                    ),
                  ),
                ],
              ),
              if (controller.editingMeta.value) ...[
                const SizedBox(height: 8),
                LumeCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      _MetaField(
                        label: 'Título do livro',
                        controller: controller.titleInput,
                        focus: controller.titleFocus,
                      ),
                      _MetaField(
                        label: 'Autor (opcional)',
                        controller: controller.authorInput,
                        focus: controller.authorFocus,
                        hint: 'Adicionar nome do autor...',
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        spacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: controller.cancelMeta,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              textStyle: text.labelSmall,
                              minimumSize: Size.zero,
                            ),
                            child: const Text('Cancelar'),
                          ),
                          FilledButton(
                            onPressed: controller.saveMeta,
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              textStyle: text.labelSmall,
                              minimumSize: Size.zero,
                            ),
                            child: const Text('Salvar'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              const LumeLabel('Status'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final status in _statuses)
                    LumePill(
                      label: switch (status) {
                        ReadingStatus.reading => 'Em leitura',
                        _ => status.label,
                      },
                      selected: controller.status.value == status,
                      onTap: () => controller.changeStatus(status),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              LumeCard(
                child: Column(
                  spacing: 16,
                  children: [
                    Row(
                      spacing: 16,
                      children: [
                        field(
                          'Horas lidas',
                          Text(formatDuration(controller.secondsRead.value), style: text.headlineSmall),
                        ),
                        field('Progresso', Text(percentLabel(book.progress), style: text.headlineSmall)),
                      ],
                    ),
                    const Divider(),
                    Row(
                      spacing: 16,
                      children: [
                        field(
                          'Início',
                          LumeMono(_date(controller.startedOn.value), color: scheme.onSurface),
                          onTap: () => _pick(context, controller.startedOn.value, controller.changeStartedOn),
                        ),
                        field('Última leitura', LumeMono(_date(lastRead), color: scheme.onSurface)),
                      ],
                    ),
                    if (controller.status.value == ReadingStatus.finished) ...[
                      const Divider(),
                      Row(
                        children: [
                          field(
                            'Concluído em',
                            LumeMono(_date(controller.finishedOn.value), color: scheme.onSurface),
                            onTap: () => _pick(context, controller.finishedOn.value, controller.changeFinishedOn),
                          ),
                          const Spacer(),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Resenha', style: text.headlineSmall),
                  InkWell(
                    onTap: controller.toggleReviewEdit,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        controller.editingReview.value ? 'Salvar' : 'Editar',
                        style: text.labelSmall?.copyWith(color: scheme.secondary),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LumeCard(
                child: controller.editingReview.value
                    ? TextField(
                        controller: controller.review,
                        autofocus: true,
                        maxLength: BookRepository.maxReviewLength,
                        maxLines: 5,
                        style: _review(text),
                        decoration: const InputDecoration.collapsed(hintText: 'Escreva sua resenha curta'),
                      )
                    : SizedBox(
                        width: double.infinity,
                        child: Text(
                          controller.savedReview.value.isEmpty
                              ? 'Ainda sem resenha. Toque em Editar para escrever.'
                              : controller.savedReview.value,
                          style: _review(text)
                              .copyWith(color: controller.savedReview.value.isEmpty ? scheme.onSurfaceVariant : null),
                        ),
                      ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => _confirmClear(context, book),
                icon: const Icon(Icons.restart_alt, size: 20),
                label: const Text('Limpar dados de leitura'),
                style: OutlinedButton.styleFrom(
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _confirmDelete(context, book),
                icon: const Icon(Icons.delete_outline, size: 20),
                label: const Text('Excluir livro'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: scheme.error,
                  backgroundColor: scheme.errorContainer.withValues(alpha: 0.5),
                  side: BorderSide(color: scheme.error.withValues(alpha: 0.4)),
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
              const SizedBox(height: 16),
            ],
          );
        }),
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context, Book book) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Limpar dados de leitura?'),
        content: Text(
          '${book.title} sai de "Em leitura" e do histórico. Progresso, horas lidas, nota, resenha, '
          'marcadores e destaques serão apagados. O livro continua na biblioteca.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Limpar')),
        ],
      ),
    );
    if (confirmed == true) await controller.clearReadingData();
  }

  void _confirmDelete(BuildContext context, Book book) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _DeleteDialog(book: book, controller: controller),
    );
  }
}

class _DeleteDialog extends StatelessWidget {
  const _DeleteDialog({required this.book, required this.controller});

  final Book book;
  final BookDetailsController controller;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final dialog = Dialog(
      backgroundColor: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      // Rola quando não cabe (paisagem ou fonte do sistema grande).
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 16,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: scheme.errorContainer, shape: BoxShape.circle),
                  child: Icon(Icons.delete_forever_outlined, color: scheme.onErrorContainer),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text('Excluir livro?', style: text.headlineMedium),
                      Text(
                        'Esta ação não pode ser desfeita.',
                        style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.errorContainer.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: scheme.error.withValues(alpha: 0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Icon(Icons.warning_amber_rounded, size: 18, color: scheme.error),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: text.bodyMedium,
                        children: [
                          const TextSpan(text: 'Ao excluir '),
                          TextSpan(
                            text: book.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const TextSpan(text: ', todo o '),
                          const TextSpan(
                            text: 'progresso de leitura',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const TextSpan(
                            text:
                                ', nota, resenha, marcadores, destaques e histórico de horas serão apagados '
                                'permanentemente.',
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Icon(Icons.info_outline, size: 18, color: scheme.onSurfaceVariant),
                Expanded(
                  child: Text(
                    'O arquivo do livro não será apagado do aparelho. Ele continuará na sua pasta, '
                    'mas o Lume vai ignorá-lo e não o adicionará de novo à biblioteca.',
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            Obx(
              () => Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: controller.deleting.value ? null : () => Get.back(),
                      style: OutlinedButton.styleFrom(
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  Expanded(
                    child: FilledButton(
                      onPressed: controller.deleting.value ? null : controller.deleteBook,
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.error,
                        foregroundColor: scheme.onError,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      child: const Text('Excluir tudo'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    // O "voltar" do aparelho não fecha o modal no meio da exclusão (sairia uma tela a mais).
    return Obx(() => PopScope(canPop: !controller.deleting.value, child: dialog));
  }
}

class _MetaButton extends StatelessWidget {
  const _MetaButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              Icon(icon, size: 18, color: scheme.secondary),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onSurface),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaField extends StatelessWidget {
  const _MetaField({required this.label, required this.controller, required this.focus, this.hint});

  final String label;
  final TextEditingController controller;
  final FocusNode focus;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: color),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(label, style: text.labelSmall),
        TextField(
          controller: controller,
          focusNode: focus,
          style: text.bodyMedium,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            isDense: true,
            filled: true,
            fillColor: scheme.surface,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            enabledBorder: border(scheme.outlineVariant),
            focusedBorder: border(scheme.primary),
          ),
        ),
      ],
    );
  }
}
