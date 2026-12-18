import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Tema da área de leitura, independente do tema do resto do app.
enum ReaderTheme {
  light('Claro'),
  sepia('Sépia'),
  dark('Escuro');

  const ReaderTheme(this.label);
  final String label;

  Color get background => switch (this) {
    light => AppTheme.light.colorScheme.surface,
    sepia => AppTheme.sepiaSurface,
    dark => AppTheme.dark.colorScheme.surface,
  };

  Color get foreground => switch (this) {
    light => AppTheme.light.colorScheme.onSurface,
    sepia => AppTheme.sepiaOnSurface,
    dark => AppTheme.dark.colorScheme.onSurface,
  };

  ThemeData get material => switch (this) {
    light => AppTheme.light,
    sepia => AppTheme.sepia,
    dark => AppTheme.dark,
  };

  /// Recolore as páginas do PDF, que têm cores próprias.
  ColorFilter? get pdfFilter => switch (this) {
    light => null,
    sepia => const ColorFilter.mode(AppTheme.sepiaSurface, BlendMode.multiply),
    // Inverte as cores.
    dark => const ColorFilter.matrix([
      -1, 0, 0, 0, 255, //
      0, -1, 0, 0, 255, //
      0, 0, -1, 0, 255, //
      0, 0, 0, 1, 0,
    ]),
  };
}
