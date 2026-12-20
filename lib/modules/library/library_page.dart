import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_pages.dart';
import '../../data/repositories/settings_repository.dart';
import '../../shared/ad_banner.dart';
import 'library_controller.dart';
import 'library_widgets.dart';

class LibraryPage extends GetView<LibraryController> {
  const LibraryPage({super.key});

  /// A prévia da estante ocupa duas fileiras, com quantas capas couberem em cada uma.
  static const _previewRows = 2;
  static const _previewHistory = 5;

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
          final side = gridSide(context);
          final previewBooks = _previewRows * shelfColumns(MediaQuery.sizeOf(context).width - 2 * side);
          final searching = controller.query.value.trim().isNotEmpty || controller.status.value != null;
          // Buscando ou filtrando, mostra tudo o que combina; senão, só as prévias.
          final shelf = searching ? controller.foundShelf : controller.shelf.take(previewBooks).toList();
          final history = searching ? controller.foundHistory : controller.history.take(_previewHistory).toList();
          final total = controller.shelf.length;
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, 16, side, 0),
                sliver: SliverList.list(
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
              if (history.isNotEmpty)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(side, 32, side, 20),
                  sliver: SliverList.list(
                    children: [
                      SectionHeader(
                        'Histórico',
                        actionLabel: searching ? null : 'Ver todo histórico',
                        onAction: () => Get.toNamed(Routes.history),
                        trailing: 'Recentes e removidos',
                      ),
                      const SizedBox(height: 16),
                      HistoryCard(
                        books: history,
                        secondsByBook: controller.secondsByBook,
                        onTap: controller.open,
                        onLongPress: controller.details,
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

/// "Todos" mais uma entrada para cada pasta das Configurações, com a contagem de livros.
/// Só os livros de dentro da pasta contam; pastas dentro dela não são lidas.
class _Folders extends StatelessWidget {
  const _Folders({required this.controller});

  final LibraryController controller;

  @override
  Widget build(BuildContext context) {
    final folders = controller.folders;
    final entries = <({String name, int count, Map<String, String> args})>[
      (name: 'Todos', count: controller.shelf.length, args: const {}),
      for (final LibraryFolder folder in folders)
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
  }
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
