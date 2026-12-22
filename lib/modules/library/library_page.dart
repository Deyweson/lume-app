import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_pages.dart';
import '../../data/repositories/settings_repository.dart';
import 'library_controller.dart';
import 'library_widgets.dart';

class LibraryPage extends GetView<LibraryController> {
  const LibraryPage({super.key});

  /// A prévia da estante ocupa duas fileiras, com quantas capas couberem em cada uma.
  static const _previewRows = 2;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 20,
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
          final side = gridSide(context);
          final previewBooks =
              _previewRows *
              shelfColumns(MediaQuery.sizeOf(context).width - MediaQuery.paddingOf(context).horizontal - 2 * side);
          final searching = controller.query.value.trim().isNotEmpty || controller.status.value != null;
          // Buscando ou filtrando, mostra tudo o que combina; senão, só as prévias.
          final shelf = searching ? controller.foundShelf : controller.shelf.take(previewBooks).toList();
          final total = controller.shelf.length;
          return CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, 16, side, 0),
                // Sem lista preguiçosa: o campo de busca não pode perder o texto ao sair da tela.
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SearchAndStatus(query: controller.query, status: controller.status),
                      const SizedBox(height: 32),
                      if (!searching) ...[
                        const SectionHeader('Pastas'),
                        const SizedBox(height: 16),
                        _Folders(controller: controller),
                        const SizedBox(height: 32),
                      ],
                      SectionHeader(
                        'Estante',
                        actionLabel: !searching && total > previewBooks ? 'Ver todos ($total)' : null,
                        onAction: () => Get.toNamed(Routes.books),
                        trailing: 'EPUB, PDF & HQ',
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
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: side),
                sliver: BookGridSliver(books: shelf, onTap: controller.open, onLongPress: controller.details),
              ),
              if (!searching && total > previewBooks)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(side, 20, side, 0),
                  sliver: SliverToBoxAdapter(
                    child: OutlinedButton.icon(
                      onPressed: () => Get.toNamed(Routes.books),
                      icon: const Icon(Icons.arrow_forward, size: 20),
                      label: const Text('Ver todos os livros'),
                    ),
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

/// "Todos" mais uma entrada para cada pasta das Configurações, com a contagem de livros.
/// Só os livros de dentro da pasta contam; pastas dentro dela não são lidas.
class _Folders extends StatelessWidget {
  const _Folders({required this.controller});

  final LibraryController controller;

  // Obx próprio: criar ou tirar uma pasta vazia não muda a estante, que é o que o Obx da tela observa.
  @override
  Widget build(BuildContext context) => Obx(() {
    final entries = <({String name, int count, Map<String, String> args})>[
      (name: 'Todos', count: controller.shelf.length, args: const {}),
      for (final LibraryFolder folder in controller.folders)
        (
          name: folder.name,
          count: controller.booksIn(folder.uri).length,
          args: {'uri': folder.uri, 'name': folder.name},
        ),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        const spacing = 12.0;
        final columns = box.maxWidth >= 600 ? 3 : 2;
        final width = (box.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final entry in entries)
              SizedBox(
                width: width,
                child: _FolderTile(
                  name: entry.name,
                  count: entry.count,
                  onTap: () => Get.toNamed(Routes.books, arguments: entry.args),
                ),
              ),
          ],
        );
      },
    );
  });
}

class _FolderTile extends StatelessWidget {
  const _FolderTile({required this.name, required this.count, required this.onTap});

  final String name;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            spacing: 12,
            children: [
              Icon(Icons.folder_outlined, size: 24, color: scheme.secondary),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                    Text('$count ${count == 1 ? 'livro' : 'livros'}', style: text.labelSmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
