import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../shared/responsive.dart';
import 'folder_picker_controller.dart';

class FolderPickerPage extends GetView<FolderPickerController> {
  const FolderPickerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final count = controller.bookCount.value;
      final folders = controller.folders.toList();
      return PopScope(
        canPop: controller.atRoot,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) controller.up();
        },
        child: Scaffold(
          appBar: AppBar(title: Text(controller.name)),
          body: SafeArea(
            child: ContentWidth(
              child: Column(
                children: [
                  Expanded(
                    child: controller.loading.value
                        ? const Center(child: CircularProgressIndicator())
                        : controller.failed.value
                        ? const Center(child: Text('Não foi possível ler esta pasta.', textAlign: TextAlign.center))
                        : folders.isEmpty
                        ? const Center(child: Text('Nenhuma subpasta aqui.'))
                        : ListView.builder(
                            // Cada pasta começa do topo.
                            key: ValueKey(controller.path.value),
                            itemCount: folders.length,
                            itemBuilder: (context, index) => ListTile(
                              leading: const Icon(Icons.folder_outlined),
                              title: Text(folders[index].name),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => controller.open(folders[index].uri),
                            ),
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          controller.loading.value || controller.failed.value
                              ? ''
                              : count == 1
                              ? '1 livro direto nesta pasta'
                              : '$count livros direto nesta pasta',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        FilledButton(
                          onPressed: controller.loading.value || controller.failed.value ? null : controller.choose,
                          child: const Text('Usar esta pasta'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}
