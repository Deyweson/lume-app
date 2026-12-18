import 'package:flutter/material.dart';

/// Ajuda para adaptar o layout a tablets: limita a largura do conteúdo e
/// centraliza, mantendo a rolagem ocupando a tela inteira.
class Responsive {
  const Responsive._();

  /// A partir desta largura (dp) a tela é tratada como tablet.
  static const tabletWidth = 600.0;

  /// Largura máxima de telas de leitura/lista (detalhes, configurações...).
  static const contentMaxWidth = 640.0;

  /// Largura máxima de telas com grade (biblioteca).
  static const gridMaxWidth = 1000.0;

  static double _width(BuildContext context) => MediaQuery.sizeOf(context).width;

  static bool isTablet(BuildContext context) => _width(context) >= tabletWidth;

  /// Tablet na horizontal, com espaço para dois painéis.
  static bool isWideLandscape(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.width >= 840 && size.width > size.height;
  }

  /// Margem lateral que centraliza um conteúdo de até [maxWidth]; nunca menor que [min].
  static double sideInset(BuildContext context, {double min = 20, double maxWidth = contentMaxWidth}) {
    final extra = (_width(context) - maxWidth) / 2;
    return extra > min ? extra : min;
  }

  /// Padding para ListView/CustomScrollView com o conteúdo centralizado.
  static EdgeInsets listPadding(
    BuildContext context, {
    double maxWidth = contentMaxWidth,
    double top = 16,
    double bottom = 20,
  }) {
    final side = sideInset(context, maxWidth: maxWidth);
    return EdgeInsets.fromLTRB(side, top, side, bottom);
  }
}

/// Centraliza o filho e limita sua largura em telas grandes.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child, this.maxWidth = Responsive.contentMaxWidth});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}
