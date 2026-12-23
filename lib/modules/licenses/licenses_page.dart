import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../shared/lume_widgets.dart';
import '../../shared/responsive.dart';
import '../library/library_widgets.dart';
import 'licenses_controller.dart';

class LicensesPage extends GetView<LicensesController> {
  const LicensesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final side = Responsive.sideInset(context);

    return Scaffold(
      appBar: AppBar(leading: const BackButton(), leadingWidth: 56, title: const Text('Licenças')),
      body: SafeArea(
        child: Obx(() {
          if (controller.loading.value) return const Center(child: CircularProgressIndicator());
          final sections = controller.sections;
          return CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, 8, side, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      Text(
                        'O Lume é feito com software e fontes de outras pessoas. '
                        'Toque em um nome para ler a licença.',
                        style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      SearchField(hint: 'Buscar licença...', onChanged: (value) => controller.query.value = value),
                    ],
                  ),
                ),
              ),
              if (sections.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.all(32),
                  sliver: SliverToBoxAdapter(
                    child: Text('Nada encontrado.', textAlign: TextAlign.center, style: text.bodyMedium),
                  ),
                ),
              for (final MapEntry(key: section, value: items) in sections.entries) ...[
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(side, 24, side, 8),
                  sliver: SliverToBoxAdapter(child: LumeLabel(section.label)),
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: side),
                  sliver: SliverList.builder(
                    itemCount: items.length,
                    itemBuilder: (context, i) => _LicenseRow(
                      item: items[i],
                      first: i == 0,
                      last: i == items.length - 1,
                      onTap: () => controller.open(items[i]),
                    ),
                  ),
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          );
        }),
      ),
    );
  }
}

/// Linha de um cartão contínuo: só a primeira e a última têm os cantos arredondados, para a lista seguir preguiçosa.
class _LicenseRow extends StatelessWidget {
  const _LicenseRow({required this.item, required this.first, required this.last, required this.onTap});

  final LicensedItem item;
  final bool first;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    const corner = Radius.circular(8);
    return Material(
      color: scheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.vertical(top: first ? corner : Radius.zero, bottom: last ? corner : Radius.zero),
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                spacing: 16,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(item.name, style: text.titleMedium),
                        Text(item.subtitle, style: text.labelSmall),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 18, color: scheme.onSurfaceVariant),
                ],
              ),
            ),
            if (!last) const Divider(),
          ],
        ),
      ),
    );
  }
}
