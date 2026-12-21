import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../home/home_page.dart';
import '../library/library_page.dart';
import '../metrics/metrics_page.dart';
import '../settings/settings_page.dart';
import 'shell_controller.dart';

/// Moldura das quatro telas principais, com o menu inferior do Stitch.
class ShellPage extends GetView<ShellController> {
  const ShellPage({super.key});

  static const _tabs = [
    (label: 'Início', icon: Icons.home_outlined, selected: Icons.home),
    (label: 'Biblioteca', icon: Icons.local_library_outlined, selected: Icons.local_library),
    (label: 'Métricas', icon: Icons.bar_chart_outlined, selected: Icons.bar_chart),
    (label: 'Ajustes', icon: Icons.settings_outlined, selected: Icons.settings),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Obx(() {
      final index = controller.index.value;
      return PopScope(
        // Em outra aba, voltar leva ao Início em vez de fechar o app.
        canPop: index == ShellController.home,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) controller.select(ShellController.home);
        },
        child: Scaffold(
          body: IndexedStack(index: index, children: const [HomePage(), LibraryPage(), MetricsPage(), SettingsPage()]),
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border(top: BorderSide(color: scheme.outlineVariant)),
            ),
            child: NavigationBar(
              height: 64,
              backgroundColor: Colors.transparent,
              elevation: 0,
              indicatorColor: scheme.primary.withValues(alpha: 0.2),
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              selectedIndex: index,
              onDestinationSelected: controller.select,
              destinations: [
                for (final tab in _tabs)
                  NavigationDestination(
                    icon: Icon(tab.icon),
                    selectedIcon: Icon(tab.selected, color: scheme.secondary),
                    label: tab.label,
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
