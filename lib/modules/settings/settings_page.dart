import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_theme.dart';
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
                      trailing: _Chevron(
                        Text(controller.themeMode.label, style: text.labelSmall?.copyWith(color: scheme.secondary)),
                      ),
                      onTap: () => _chooseTheme(context),
                    ),
                    const Divider(),
                    row(
                      title: 'Lembrete de meta diária',
                      subtitle: controller.reminder.value.enabled
                          ? 'Notificar às ${controller.reminder.value.timeLabel}'
                          : 'Desativado',
                      trailing: _Chevron(
                        LumeMono(controller.reminder.value.enabled ? 'Ativo' : 'Inativo', color: scheme.secondary),
                      ),
                      onTap: _editReminder,
                    ),
                    const Divider(),
                    row(
                      title: 'Manual do Lume',
                      subtitle: 'Como usar o app, sempre à mão',
                      trailing: _Chevron(Icon(Icons.menu_book_outlined, size: 20, color: scheme.secondary)),
                      onTap: controller.openManual,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Metas de leitura', style: text.headlineSmall),
                Text('Ajuste diário e anual', style: text.labelSmall),
              ],
            ),
            const SizedBox(height: 16),
            Obx(
              () => _GoalCard(
                title: 'Meta diária',
                subtitle: 'Tempo mínimo de leitura por dia',
                value: '${controller.dailyMinutes.value} min',
                name: 'diária',
                onLess: () => controller.changeDaily(-5),
                onMore: () => controller.changeDaily(5),
              ),
            ),
            const SizedBox(height: 16),
            Obx(
              () => _GoalCard(
                title: 'Meta anual',
                subtitle: 'Livros concluídos em ${DateTime.now().year}',
                value: '${controller.annualBooks.value} liv.',
                name: 'anual',
                onLess: () => controller.changeAnnual(-1),
                onMore: () => controller.changeAnnual(1),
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

class _Chevron extends StatelessWidget {
  const _Chevron(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      child,
      Icon(Icons.chevron_right, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
    ],
  );
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.name,
    required this.onLess,
    required this.onMore,
  });

  final String title;
  final String subtitle;
  final String value;
  final String name;
  final VoidCallback onLess;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return LumeCard(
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
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              _StepButton(icon: Icons.remove, tooltip: 'Reduzir meta $name', onPressed: onLess),
              SizedBox(
                width: 52,
                child: Text(
                  value,
                  textAlign: TextAlign.center,
                  style: AppTheme.mono(context, color: scheme.onSurface),
                ),
              ),
              _StepButton(icon: Icons.add, tooltip: 'Aumentar meta $name', onPressed: onMore),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      style: IconButton.styleFrom(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: scheme.outlineVariant),
        fixedSize: const Size(32, 32),
        minimumSize: const Size(32, 32),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}
