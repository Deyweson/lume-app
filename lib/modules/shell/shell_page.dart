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
          bottomNavigationBar: SafeArea(
            minimum: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: _FloatingBar(tabs: _tabs, selected: index, onSelected: controller.select),
            ),
          ),
        ),
      );
    });
  }
}

/// Barra flutuante em cápsula: a aba ativa abre uma pílula com ícone e nome, as outras mostram só o ícone.
class _FloatingBar extends StatelessWidget {
  const _FloatingBar({required this.tabs, required this.selected, required this.onSelected});

  final List<({String label, IconData icon, IconData selected})> tabs;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: scheme.outlineVariant),
        boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 16, offset: Offset(0, 6))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < tabs.length; i++)
            Semantics(
              button: true,
              selected: i == selected,
              label: tabs[i].label,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  height: 48,
                  padding: EdgeInsets.symmetric(horizontal: i == selected ? 18 : 14),
                  decoration: BoxDecoration(
                    color: i == selected ? scheme.primary.withValues(alpha: 0.2) : Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: [
                      Icon(
                        i == selected ? tabs[i].selected : tabs[i].icon,
                        size: 24,
                        color: i == selected ? scheme.secondary : scheme.onSurfaceVariant,
                      ),
                      if (i == selected) Text(tabs[i].label, style: text.labelLarge?.copyWith(color: scheme.secondary)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
