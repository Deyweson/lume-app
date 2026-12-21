import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/repositories/settings_repository.dart';
import '../../shared/book_cover.dart';
import '../../shared/lume_widgets.dart';
import 'settings_controller.dart';
import 'settings_sheets.dart';
import '../../shared/responsive.dart';

class SettingsPage extends GetView<SettingsController> {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    Widget row({required String title, required String subtitle, required Widget trailing, VoidCallback? onTap}) =>
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              spacing: 16,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(title, style: text.titleMedium),
                      Text(subtitle, style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                trailing,
              ],
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, titleSpacing: 20, title: const Text('Configurações')),
      body: SafeArea(
        child: ListView(
          padding: Responsive.listPadding(context),
          children: [
            Obx(() {
              final count = controller.folders.length;
              final scanning = controller.scanning.value;
              final total = controller.total.value;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Pastas da biblioteca', style: text.headlineSmall),
                      Text('$count ${count == 1 ? 'pasta' : 'pastas'}', style: text.labelSmall),
                    ],
                  ),
                  LumeCard(
                    padding: EdgeInsets.zero,
                    child: count == 0
                        ? Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'Nenhuma pasta escolhida. Adicione uma para o app encontrar seus livros.',
                              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < count; i++) ...[
                                if (i > 0) const Divider(),
                                _FolderRow(
                                  folder: controller.folders[i],
                                  onRemove: () => controller.removeFolder(controller.folders[i]),
                                ),
                              ],
                            ],
                          ),
                  ),
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: scanning ? null : () => controller.chooseFolder(),
                          icon: Icon(Icons.create_new_folder_outlined, size: 20, color: scheme.secondary),
                          label: const Text('Adicionar pasta'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                        ),
                      ),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: scanning ? null : controller.scan,
                          icon: const Icon(Icons.cloud_sync_outlined, size: 20),
                          label: Text(scanning ? 'Varrendo…' : 'Varrer livros'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (scanning)
                    LumeCard(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        spacing: 4,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Varrendo $count ${count == 1 ? 'pasta' : 'pastas'} · ${controller.done.value} de $total arquivos',
                                  style: text.labelSmall,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (total > 0)
                                LumeMono(percentLabel(controller.done.value / total), color: scheme.secondary),
                            ],
                          ),
                          LumeProgressBar(value: total == 0 ? null : controller.done.value / total),
                        ],
                      ),
                    ),
                ],
              );
            }),
            const SizedBox(height: 32),
            Text('Preferências', style: text.headlineSmall),
            const SizedBox(height: 16),
            Obx(
              () => LumeCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    row(
                      title: 'Tema do aplicativo',
                      subtitle: 'Claro, Sépia ou Noturno',
                      trailing: Text(
                        controller.themeMode.label,
                        style: text.labelSmall?.copyWith(color: scheme.secondary),
                      ),
                      onTap: () => _chooseTheme(context),
                    ),
                    const Divider(),
                    row(
                      title: 'Lembrete de meta diária',
                      subtitle: controller.reminder.value.enabled
                          ? 'Notificar às ${controller.reminder.value.timeLabel}'
                          : 'Desativado',
                      trailing: LumeMono(
                        controller.reminder.value.enabled ? 'Ativo' : 'Inativo',
                        color: scheme.secondary,
                      ),
                      onTap: _editReminder,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _editReminder() {
    LumeSheet.show(
      ReminderSheet(
        current: controller.reminder.value,
        onSave: controller.saveReminder,
        onAllowNotifications: controller.allowNotifications,
      ),
    );
  }

  void _chooseTheme(BuildContext context) {
    LumeSheet.show(ThemeSheet(current: controller.themeMode, onApply: controller.changeTheme));
  }
}

class _FolderRow extends StatelessWidget {
  const _FolderRow({required this.folder, required this.onRemove});

  final LibraryFolder folder;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        spacing: 8,
        children: [
          Icon(Icons.folder_outlined, size: 18, color: scheme.secondary),
          Expanded(child: Text(folder.name, style: Theme.of(context).textTheme.bodyMedium)),
          InkResponse(
            onTap: onRemove,
            radius: 16,
            child: Tooltip(
              message: 'Remover pasta ${folder.name}',
              child: SizedBox(
                width: 28,
                height: 28,
                child: Icon(Icons.close, size: 16, color: scheme.onSurfaceVariant),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
