import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../shared/ad_banner.dart';

import '../../app/theme/app_theme.dart';
import '../../data/database/database.dart';
import '../../services/reading/metrics.dart';
import '../../shared/book_cover.dart';
import '../../shared/lume_widgets.dart';
import 'library_controller.dart';
import '../../shared/responsive.dart';

/// Título de livro no Stitch: Crimson Pro 16/22 negrito (font-headline + title-md).
TextStyle _bookTitle(TextTheme text) =>
    text.headlineSmall!.copyWith(fontSize: 16, height: 22 / 16, fontWeight: FontWeight.w700);

class LibraryPage extends GetView<LibraryController> {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      bottomNavigationBar: const AdBanner(),
      appBar: AppBar(
        leading: const BackButton(),
        leadingWidth: 56,
        title: const Text('Biblioteca'),
        actions: [
          Obx(() {
            final count = controller.shelf.length;
            return Text('$count ${count == 1 ? 'livro' : 'livros'}', style: text.labelSmall);
          }),
          const SizedBox(width: 20),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final shelf = controller.foundShelf;
          final history = controller.foundHistory;
          final side = Responsive.sideInset(context, maxWidth: Responsive.gridMaxWidth);
          final searching = controller.query.value.trim().isNotEmpty || controller.status.value != null;
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, 16, side, 0),
                sliver: SliverList.list(
                  children: [
                    _SearchField(onChanged: (value) => controller.query.value = value),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (label, value) in const [
                          ('Em leitura', ReadingStatus.reading),
                          ('Concluído', ReadingStatus.finished),
                          ('Quero ler', ReadingStatus.wantToRead),
                        ])
                          _StatusChip(
                            label: label,
                            selected: controller.status.value == value,
                            onTap: () => controller.toggleStatus(value),
                          ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Estante', style: text.headlineSmall),
                        Text('EPUB, PDF & HQ', style: text.labelSmall),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (shelf.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Text(
                          searching ? 'Nenhum livro encontrado.' : 'Nenhum livro na estante ainda.',
                          textAlign: TextAlign.center,
                          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ),
                  ],
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: side),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    // Colunas pela largura; a altura de cada item é capa 2:3 + texto, sem sobra.
                    const spacing = 16.0;
                    final columns = (constraints.crossAxisExtent / (140 + spacing)).ceil().clamp(1, 20);
                    final itemWidth = (constraints.crossAxisExtent - spacing * (columns - 1)) / columns;
                    final textHeight = MediaQuery.textScalerOf(context).scale(60) + 8;
                    return SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisExtent: itemWidth * 1.5 + textHeight,
                        crossAxisSpacing: spacing,
                        mainAxisSpacing: 20,
                      ),
                      itemCount: shelf.length,
                      itemBuilder: (context, index) => _ShelfItem(
                        book: shelf[index],
                        onTap: () => controller.open(shelf[index]),
                        onLongPress: () => controller.details(shelf[index]),
                      ),
                    );
                  },
                ),
              ),
              if (history.isNotEmpty)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(side, 32, side, 20),
                  sliver: SliverList.list(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Histórico', style: text.headlineSmall),
                          Text('Recentes e removidos', style: text.labelSmall),
                        ],
                      ),
                      const SizedBox(height: 16),
                      LumeCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (var i = 0; i < history.length; i++) ...[
                              if (i > 0) const Divider(),
                              _HistoryRow(
                                book: history[i],
                                seconds: controller.secondsByBook[history[i].id] ?? 0,
                                onTap: () => controller.open(history[i]),
                                onLongPress: () => controller.details(history[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 8)),
            ],
          );
        }),
      ),
    );
  }
}

class _SearchField extends StatefulWidget {
  const _SearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _focus.hasFocus ? scheme.primary : scheme.outlineVariant),
      ),
      child: Row(
        spacing: 8,
        children: [
          Icon(Icons.search, size: 20, color: scheme.onSurfaceVariant),
          Expanded(
            child: TextField(
              focusNode: _focus,
              onChanged: widget.onChanged,
              style: text.bodyMedium,
              decoration: InputDecoration(
                hintText: 'Buscar título ou autor...',
                hintStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? scheme.primary : scheme.surfaceContainerLow,
        shape: StadiumBorder(side: BorderSide(color: selected ? scheme.primary : scheme.outlineVariant)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Text(
              label,
              style: text.labelSmall?.copyWith(color: selected ? scheme.onPrimary : scheme.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShelfItem extends StatelessWidget {
  const _ShelfItem({required this.book, required this.onTap, required this.onLongPress});

  final Book book;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          AspectRatio(
            aspectRatio: 2 / 3,
            child: BookCover(book, width: double.infinity),
          ),
          // Até duas linhas, com reticências, para as capas não ficarem desalinhadas.
          Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: _bookTitle(text).copyWith(height: 1.2)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              LumeMono(percentLabel(book.progress)),
              Text(book.format.name.toUpperCase(), style: text.labelSmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.book, required this.seconds, required this.onTap, required this.onLongPress});

  final Book book;
  final int seconds;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  static String _short(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';

  String _when(DateTime date, DateTime now) {
    final today = DateUtils.dateOnly(now);
    final day = DateUtils.dateOnly(date);
    if (day == today) return 'hoje';
    if (day == today.subtract(const Duration(days: 1))) return 'ontem';
    return _short(day);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final last = book.lastOpenedAt ?? book.updatedAt;
    final opened = _when(last, DateTime.now());
    final finishedOn = book.finishedOn;
    final subtitle = book.fileMissing
        ? book.status == ReadingStatus.finished
              ? '${book.author} · Concluído em ${_short(finishedOn ?? last)}'
              : book.lastOpenedAt == null
              ? '${book.author} · Removido da estante'
              : '${book.author} · ${percentLabel(book.progress)} lido em ${_short(last)}'
        : 'Aberto $opened · ${percentLabel(book.progress)} lido';

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          spacing: 16,
          children: [
            if (book.fileMissing)
              // Arquivo apagado: capa genérica, os dados do livro continuam salvos.
              Container(
                width: 44,
                height: 66,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Icon(Icons.insert_drive_file_outlined, size: 20, color: scheme.onSurfaceVariant),
              )
            else
              BookCover(book, width: 44, height: 66),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: _bookTitle(text)),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (book.fileMissing)
              Tooltip(
                message: 'Arquivo apagado',
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(color: scheme.error, shape: BoxShape.circle),
                  child: Icon(Icons.delete_outline, size: 18, color: scheme.onError),
                ),
              )
            else if (seconds > 0)
              Text(formatDuration(seconds), style: AppTheme.mono(context)),
          ],
        ),
      ),
    );
  }
}
