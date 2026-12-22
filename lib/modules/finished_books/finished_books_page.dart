import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/database/database.dart';
import '../../services/reading/metrics.dart';
import '../../shared/book_cover.dart';
import '../../shared/lume_widgets.dart';
import 'finished_books_controller.dart';
import '../../shared/responsive.dart';

class FinishedBooksPage extends GetView<FinishedBooksController> {
  const FinishedBooksPage({super.key});

  static String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        leadingWidth: 56,
        title: const Text('Livros lidos'),
        actions: [
          Obx(() {
            final count = controller.books.length;
            return Text('$count ${count == 1 ? 'concluído' : 'concluídos'}', style: text.labelSmall);
          }),
          const SizedBox(width: 20),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final books = controller.visible;
          final filtering = controller.query.value.trim().isNotEmpty || controller.stars.value != null;
          // Copiado aqui para o Obx observar: o itemBuilder roda depois dele.
          final seconds = Map.of(controller.secondsByBook);
          final header = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Row(
                  spacing: 8,
                  children: [
                    Icon(Icons.search, size: 20, color: scheme.onSurfaceVariant),
                    Expanded(
                      // O valor inicial devolve o texto quando o campo sai da tela na rolagem e volta.
                      child: TextFormField(
                        initialValue: controller.query.value,
                        onChanged: (value) => controller.query.value = value,
                        style: text.bodyMedium,
                        decoration: InputDecoration(
                          hintText: 'Buscar livro lido ou autor...',
                          hintStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _FilterChip(
                    label: 'Todos',
                    selected: controller.stars.value == null,
                    onTap: () => controller.stars.value = null,
                  ),
                  for (final stars in [5, 4, 3, 2, 1])
                    _FilterChip(
                      label: '$stars',
                      stars: true,
                      semantics: stars == 1 ? '1 estrela' : '$stars estrelas',
                      selected: controller.stars.value == stars,
                      onTap: () => controller.stars.value = stars,
                    ),
                ],
              ),
              const SizedBox(height: 20),
              if (books.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Column(
                    spacing: 8,
                    children: [
                      Icon(Icons.auto_stories_outlined, size: 48, color: scheme.outline),
                      Text(
                        filtering ? 'Nenhum livro encontrado' : 'Nenhum livro concluído ainda',
                        textAlign: TextAlign.center,
                        style: text.headlineSmall,
                      ),
                      Text(
                        filtering
                            ? 'Tente outra busca ou outro filtro.'
                            : 'Quando você marcar um livro como Concluído, ele aparece aqui.',
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
            ],
          );
          return ListView.builder(
            padding: Responsive.listPadding(context),
            itemCount: books.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) return header;
              final book = books[index - 1];
              return Padding(
                key: ValueKey(book.id),
                padding: const EdgeInsets.only(bottom: 16),
                child: _FinishedCard(book: book, seconds: seconds[book.id] ?? 0, onTap: () => controller.details(book)),
              );
            },
          );
        }),
      ),
    );
  }
}

/// Filtro em pílula: "Todos" ou a nota com uma estrela (5, 4, 3, 2, 1).
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.stars = false,
    this.semantics,
  });

  final String label;
  final bool selected;
  final bool stars;
  final String? semantics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.onPrimary : scheme.onSurfaceVariant;
    return Semantics(
      label: semantics,
      button: true,
      selected: selected,
      child: Material(
        color: selected ? scheme.primary : scheme.surfaceContainerLow,
        shape: StadiumBorder(side: selected ? BorderSide.none : BorderSide(color: scheme.outlineVariant)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: stars ? 10 : 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                ExcludeSemantics(
                  child: Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color)),
                ),
                if (stars) Icon(Icons.star, size: 14, color: selected ? scheme.onPrimary : scheme.secondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FinishedCard extends StatelessWidget {
  const _FinishedCard({required this.book, required this.seconds, required this.onTap});

  final Book book;
  final int seconds;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final finished = book.finishedOn;
    final rating = book.rating ?? 0;
    final details = [
      if (finished != null) 'Concluído em ${FinishedBooksPage._date(finished)}',
      if (seconds > 0) hoursLabel(seconds),
    ].join(' · ');

    return LumeCard(
      onTap: onTap,
      child: Row(
        spacing: 16,
        children: [
          BookCover(book, width: 64, height: 96),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.headlineSmall?.copyWith(height: 1.15),
                ),
                Text(
                  book.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
                Row(
                  children: [
                    for (var star = 1; star <= 5; star++)
                      Icon(
                        star <= rating ? Icons.star : Icons.star_border,
                        size: 16,
                        color: star <= rating ? scheme.secondary : scheme.onSurfaceVariant,
                      ),
                    const SizedBox(width: 6),
                    LumeMono('$rating/5'),
                  ],
                ),
                if (details.isNotEmpty) Text(details, style: text.labelSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
