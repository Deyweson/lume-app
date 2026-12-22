import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'book_list_controller.dart';
import 'library_widgets.dart';

/// Todos os livros em ordem, ou os livros de uma pasta.
class BookListPage extends GetView<BookListController> {
  const BookListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final side = gridSide(context);
    final inFolder = controller.folderUri != null;
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        leadingWidth: 56,
        title: Row(
          spacing: 8,
          children: [
            if (inFolder) Icon(Icons.folder_outlined, size: 22, color: scheme.secondary),
            Flexible(
              child: Text(inFolder ? controller.title ?? 'Pasta' : 'Todos os livros', overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          Obx(() {
            final count = controller.all.length;
            return Text('$count ${count == 1 ? 'livro' : 'livros'}', style: text.labelSmall);
          }),
          const SizedBox(width: 20),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final books = controller.found;
          final searching = controller.query.value.trim().isNotEmpty || controller.status.value != null;
          return CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, 16, side, 16),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SearchAndStatus(
                        query: controller.query,
                        status: controller.status,
                        hint: inFolder ? 'Buscar em ${controller.title}...' : 'Buscar título ou autor...',
                      ),
                      if (books.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Text(
                            searching ? 'Nenhum livro encontrado.' : 'Nenhum livro aqui ainda.',
                            textAlign: TextAlign.center,
                            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, 0, side, 24),
                sliver: BookGridSliver(
                  books: books,
                  onTap: controller.library.open,
                  onLongPress: controller.library.details,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

/// Todo o histórico, com busca.
class HistoryPage extends GetView<HistoryController> {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final side = gridSide(context);
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        leadingWidth: 56,
        title: const Text('Histórico'),
        actions: [
          Obx(() {
            final count = controller.library.history.length;
            return Text('$count ${count == 1 ? 'registro' : 'registros'}', style: text.labelSmall);
          }),
          const SizedBox(width: 20),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final books = controller.found;
          final searching = controller.query.value.trim().isNotEmpty || controller.status.value != null;
          // Copiado aqui para o Obx observar as horas: a lista monta as linhas depois.
          final seconds = Map.of(controller.library.secondsByBook);
          return CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, 16, side, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SearchAndStatus(
                        query: controller.query,
                        status: controller.status,
                        hint: 'Buscar no histórico...',
                      ),
                      const SizedBox(height: 16),
                      if (books.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Text(
                            searching ? 'Nenhum registro encontrado.' : 'Nada no histórico ainda.',
                            textAlign: TextAlign.center,
                            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, 0, side, 24),
                sliver: books.isEmpty
                    ? const SliverToBoxAdapter()
                    : HistorySliver(
                        books: books,
                        secondsByBook: seconds,
                        onTap: controller.library.open,
                        onLongPress: controller.library.details,
                      ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
