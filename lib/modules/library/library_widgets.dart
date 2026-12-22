import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get/get.dart';

import '../../app/theme/app_theme.dart';
import '../../data/database/database.dart';
import '../../services/reading/metrics.dart';
import '../../shared/book_cover.dart';
import '../../shared/lume_widgets.dart';
import '../../shared/responsive.dart';

/// Título de livro no Stitch: Crimson Pro 16/22 negrito (font-headline + title-md).
TextStyle bookTitle(TextTheme text) =>
    text.headlineSmall!.copyWith(fontSize: 16, height: 22 / 16, fontWeight: FontWeight.w700);

class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.onChanged, this.hint = 'Buscar título ou autor...'});

  final ValueChanged<String> onChanged;
  final String hint;

  @override
  State<SearchField> createState() => SearchFieldState();
}

class SearchFieldState extends State<SearchField> {
  final _focus = FocusNode();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _focus.dispose();
    super.dispose();
  }

  // Espera o usuário parar de digitar um instante antes de filtrar centenas de livros.
  void _changed(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () => widget.onChanged(value));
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
              onChanged: _changed,
              style: text.bodyMedium,
              decoration: InputDecoration(
                hintText: widget.hint,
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

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.selected, required this.onTap});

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

class ShelfItem extends StatelessWidget {
  const ShelfItem({super.key, required this.book, required this.onTap, required this.onLongPress});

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
          Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: bookTitle(text).copyWith(height: 1.2)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              LumeMono(percentLabel(book.progress)),
              // Com a fonte do sistema grande, o formato encurta em vez de estourar a capa.
              Flexible(
                child: Text(
                  book.format.name.toUpperCase(),
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelSmall,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class HistoryRow extends StatelessWidget {
  const HistoryRow({
    super.key,
    required this.book,
    required this.seconds,
    required this.onTap,
    required this.onLongPress,
  });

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
                  Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: bookTitle(text)),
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

/// Busca e chips de status; quem usa guarda o texto e o status.
class SearchAndStatus extends StatelessWidget {
  const SearchAndStatus({
    super.key,
    required this.query,
    required this.status,
    this.hint = 'Buscar título ou autor...',
  });

  final RxString query;
  final Rx<ReadingStatus?> status;
  final String hint;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      SearchField(onChanged: (value) => query.value = value, hint: hint),
      Obx(
        () => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, value) in const [
              ('Em leitura', ReadingStatus.reading),
              ('Concluído', ReadingStatus.finished),
              ('Quero ler', ReadingStatus.wantToRead),
            ])
              StatusChip(
                label: label,
                selected: status.value == value,
                onTap: () => status.value = status.value == value ? null : value,
              ),
          ],
        ),
      ),
    ],
  );
}

/// Título de seção com um botão ou texto à direita.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.actionLabel, this.onAction, this.trailing});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      spacing: 8,
      children: [
        Text(title, style: text.headlineSmall),
        if (actionLabel != null)
          Flexible(
            child: InkWell(
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  actionLabel!,
                  textAlign: TextAlign.end,
                  style: text.labelSmall?.copyWith(color: scheme.primary),
                ),
              ),
            ),
          )
        else if (trailing != null)
          Flexible(
            child: Text(trailing!, textAlign: TextAlign.end, style: text.labelSmall),
          ),
      ],
    );
  }
}

/// Colunas da grade de capas para uma largura útil de [extent] (cada capa tem uns 140 de largura).
int shelfColumns(double extent) => (extent / (140 + 16)).ceil().clamp(1, 20);

/// Grade de capas, com as colunas escolhidas pela largura. Capa 2:3 mais o texto, sem sobra.
class BookGridSliver extends StatelessWidget {
  const BookGridSliver({super.key, required this.books, required this.onTap, required this.onLongPress});

  final List<Book> books;
  final void Function(Book) onTap;
  final void Function(Book) onLongPress;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    // Duas linhas de título (16 × 1,2), a linha da porcentagem (12/16) e os espaçamentos.
    final textHeight = scaler.scale(16) * 2.4 + scaler.scale(12) * 16 / 12 + 14;
    return SliverGrid.builder(
      gridDelegate: _ShelfGridDelegate(textHeight),
      itemCount: books.length,
      itemBuilder: (context, index) =>
          ShelfItem(book: books[index], onTap: () => onTap(books[index]), onLongPress: () => onLongPress(books[index])),
    );
  }
}

// Calcula as colunas no layout: um SliverLayoutBuilder reconstruiria as capas visíveis a cada quadro da rolagem.
class _ShelfGridDelegate extends SliverGridDelegate {
  const _ShelfGridDelegate(this.textHeight);

  final double textHeight;

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) {
    const spacing = 16.0;
    final columns = shelfColumns(constraints.crossAxisExtent);
    final width = (constraints.crossAxisExtent - spacing * (columns - 1)) / columns;
    final height = width * 1.5 + textHeight;
    return SliverGridRegularTileLayout(
      crossAxisCount: columns,
      mainAxisStride: height + 20,
      crossAxisStride: width + spacing,
      childMainAxisExtent: height,
      childCrossAxisExtent: width,
      reverseCrossAxis: axisDirectionIsReversed(constraints.crossAxisDirection),
    );
  }

  @override
  bool shouldRelayout(_ShelfGridDelegate oldDelegate) => oldDelegate.textHeight != textHeight;
}

/// Linhas do histórico dentro de um cartão, montadas só quando aparecem na tela.
class HistorySliver extends StatelessWidget {
  const HistorySliver({
    super.key,
    required this.books,
    required this.secondsByBook,
    required this.onTap,
    required this.onLongPress,
  });

  final List<Book> books;
  final Map<String, int> secondsByBook;
  final void Function(Book) onTap;
  final void Function(Book) onLongPress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const radius = Radius.circular(8);
    return DecoratedSliver(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: const BorderRadius.all(radius),
        border: Border.all(color: scheme.outlineVariant),
      ),
      sliver: SliverList.separated(
        itemCount: books.length,
        separatorBuilder: (_, _) => const Divider(),
        itemBuilder: (context, index) => Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.vertical(
            top: index == 0 ? radius : Radius.zero,
            bottom: index == books.length - 1 ? radius : Radius.zero,
          ),
          clipBehavior: Clip.antiAlias,
          child: HistoryRow(
            book: books[index],
            seconds: secondsByBook[books[index].id] ?? 0,
            onTap: () => onTap(books[index]),
            onLongPress: () => onLongPress(books[index]),
          ),
        ),
      ),
    );
  }
}

/// Margem lateral usada nas telas com grade.
double gridSide(BuildContext context) => Responsive.sideInset(context, maxWidth: Responsive.gridMaxWidth);
