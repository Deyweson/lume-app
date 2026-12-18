import 'package:flutter/material.dart';

import '../app/theme/app_theme.dart';

/// Cartão do design: fundo em tom de papel e contorno fino, sem sombra.
class LumeCard extends StatelessWidget {
  const LumeCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
    this.borderWidth = 1,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: borderColor ?? scheme.outlineVariant, width: borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Barra de progresso fina e arredondada.
class LumeProgressBar extends StatelessWidget {
  const LumeProgressBar({super.key, required this.value, this.height = 6});

  /// De 0 a 1; nulo deixa a barra indeterminada.
  final double? value;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(999),
    child: LinearProgressIndicator(
      value: value?.clamp(0.0, 1.0),
      minHeight: height,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
    ),
  );
}

/// Rótulo pequeno em caixa alta, como "SUA LEITURA".
class LumeLabel extends StatelessWidget {
  const LumeLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.2, color: color),
  );
}

/// Botão em pílula que alterna entre selecionado e não selecionado
/// (status, período do gráfico, tema).
class LumePill extends StatelessWidget {
  const LumePill({super.key, required this.label, required this.selected, required this.onTap, this.expand = false});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.labelMedium;
    return Material(
      color: selected ? scheme.primary : scheme.surfaceContainerLow,
      shape: StadiumBorder(side: selected ? BorderSide.none : BorderSide(color: scheme.outlineVariant)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style?.copyWith(color: selected ? scheme.onPrimary : scheme.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

/// Botão redondo só com ícone, usado nos cabeçalhos.
class LumeIconButton extends StatelessWidget {
  const LumeIconButton({super.key, required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(tooltip: tooltip, onPressed: onPressed, icon: Icon(icon, size: 22));
}

/// Texto numérico em fonte monoespaçada (porcentagem, página, data).
class LumeMono extends StatelessWidget {
  const LumeMono(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(text, style: AppTheme.mono(context, color: color));
}
