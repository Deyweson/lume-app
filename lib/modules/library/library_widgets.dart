import 'dart:async';

import 'package:flutter/material.dart';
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
              Text(book.format.name.toUpperCase(), style: text.labelSmall),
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

/// Espera o usuário parar de digitar um instante antes de filtrar centenas de livros.
ValueChanged<String> _debounced(ValueChanged<String> action) {
  Timer? timer;
  return (value) {
    timer?.cancel();
    timer = Timer(const Duration(milliseconds: 200), () => action(value));
  };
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
      SearchField(onChanged: _debounced((value) => query.value = value), hint: hint),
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
      children: [
        Text(title, style: text.headlineSmall),
        if (actionLabel != null)
          InkWell(
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(actionLabel!, style: text.labelSmall?.copyWith(color: scheme.primary)),
            ),
          )
        else if (trailing != null)
          Text(trailing!, style: text.labelSmall),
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
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      const spacing = 16.0;
      final columns = shelfColumns(constraints.crossAxisExtent);
      final itemWidth = (constraints.crossAxisExtent - spacing * (columns - 1)) / columns;
      final textHeight = MediaQuery.textScalerOf(context).scale(60) + 8;
      return SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisExtent: itemWidth * 1.5 + textHeight,
          crossAxisSpacing: spacing,
          mainAxisSpacing: 20,
        ),
        itemCount: books.length,
        itemBuilder: (context, index) => ShelfItem(
          book: books[index],
          onTap: () => onTap(books[index]),
          onLongPress: () => onLongPress(books[index]),
        ),
      );
    },
  );
}

/// Linhas do histórico dentro de um cartão.
class HistoryCard extends StatelessWidget {
  const HistoryCard({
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
  Widget build(BuildContext context) => LumeCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (var i = 0; i < books.length; i++) ...[
          if (i > 0) const Divider(),
          HistoryRow(
            book: books[i],
            seconds: secondsByBook[books[i].id] ?? 0,
            onTap: () => onTap(books[i]),
            onLongPress: () => onLongPress(books[i]),
          ),
        ],
      ],
    ),
  );
}

/// Margem lateral usada nas telas com grade.
double gridSide(BuildContext context) => Responsive.sideInset(context, maxWidth: Responsive.gridMaxWidth);
