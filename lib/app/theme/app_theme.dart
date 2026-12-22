import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tema do aplicativo (nas Configurações) e da leitura.
enum AppThemeMode {
  light('Claro'),
  sepia('Sépia'),
  dark('Noturno');

  const AppThemeMode(this.label);
  final String label;

  static AppThemeMode fromName(String? name) =>
      values.firstWhere((m) => m.name == name, orElse: () => AppThemeMode.light);
}

/// Cores e tipografia do design "Lume": papel quente, hairlines no lugar de
/// sombras, Crimson Pro nos títulos e Lato nos controles.
abstract class AppTheme {
  static const sepiaSurface = Color(0xFFF4ECD8);
  static const sepiaOnSurface = Color(0xFF3B2F23);
  static const highlight = Color(0xFFFFD54F);

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFFFD8A42),
    onPrimary: Color(0xFF682C00),
    primaryContainer: Color(0xFFE06D22),
    onPrimaryContainer: Color(0xFF272727),
    secondary: Color(0xFF9B4500),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFFD8A42),
    onSecondaryContainer: Color(0xFF682C00),
    tertiary: Color(0xFF004172),
    onTertiary: Color(0xFFFFFFFF),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF93000A),
    surface: Color(0xFFFBF9F6),
    onSurface: Color(0xFF1B1C1A),
    onSurfaceVariant: Color(0xFF57423C),
    surfaceDim: Color(0xFFDBDAD7),
    surfaceBright: Color(0xFFFBF9F6),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF5F3F0),
    surfaceContainer: Color(0xFFEFEEEB),
    surfaceContainerHigh: Color(0xFFEAE8E5),
    surfaceContainerHighest: Color(0xFFE4E2DF),
    outline: Color(0xFF8B716A),
    outlineVariant: Color(0xFFDEC0B7),
    inverseSurface: Color(0xFF30312F),
    onInverseSurface: Color(0xFFF2F0ED),
    inversePrimary: Color(0xFFFFB59F),
  );

  static const _sepiaScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFFFD8A42),
    onPrimary: Color(0xFF682C00),
    primaryContainer: Color(0xFFE06D22),
    onPrimaryContainer: Color(0xFF272727),
    secondary: Color(0xFF9B4500),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFFD8A42),
    onSecondaryContainer: Color(0xFF682C00),
    tertiary: Color(0xFF004172),
    onTertiary: Color(0xFFFFFFFF),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF93000A),
    surface: sepiaSurface,
    onSurface: sepiaOnSurface,
    onSurfaceVariant: Color(0xFF6B5B4B),
    surfaceContainerLowest: Color(0xFFFAF5E8),
    surfaceContainerLow: Color(0xFFEFE6D0),
    surfaceContainer: Color(0xFFEAE0C8),
    surfaceContainerHigh: Color(0xFFE3D8BD),
    surfaceContainerHighest: Color(0xFFDCCFB0),
    outline: Color(0xFFA89878),
    outlineVariant: Color(0xFFC8B89A),
  );

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFAB4C00),
    onPrimary: Color(0xFFFFE2D5),
    primaryContainer: Color(0xFF9A3412),
    onPrimaryContainer: Color(0xFFFFBDA9),
    secondary: Color(0xFFFFB68E),
    onSecondary: Color(0xFF532200),
    secondaryContainer: Color(0xFFAB4C00),
    onSecondaryContainer: Color(0xFFFFE2D5),
    tertiary: Color(0xFFA0CAFF),
    onTertiary: Color(0xFF003259),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF131412),
    onSurface: Color(0xFFE4E2DF),
    onSurfaceVariant: Color(0xFFDEC0B7),
    surfaceDim: Color(0xFF131412),
    surfaceBright: Color(0xFF393938),
    surfaceContainerLowest: Color(0xFF0E0E0D),
    surfaceContainerLow: Color(0xFF1B1C1A),
    surfaceContainer: Color(0xFF1F201E),
    surfaceContainerHigh: Color(0xFF2A2A28),
    surfaceContainerHighest: Color(0xFF343533),
    outline: Color(0xFFA68B83),
    outlineVariant: Color(0xFF57423C),
    inverseSurface: Color(0xFFE4E2DF),
    onInverseSurface: Color(0xFF30312F),
    inversePrimary: Color(0xFFA53C19),
  );

  static final light = _theme(_lightScheme);
  static final sepia = _theme(_sepiaScheme);
  static final dark = _theme(_darkScheme);

  static ThemeData forMode(AppThemeMode mode) => switch (mode) {
    AppThemeMode.light => light,
    AppThemeMode.sepia => sepia,
    AppThemeMode.dark => dark,
  };

  /// Fonte monoespaçada para porcentagens, páginas e datas.
  static TextStyle mono(BuildContext context, {Color? color}) => GoogleFonts.sourceCodePro(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 16 / 12,
    color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static ThemeData _theme(ColorScheme scheme) {
    final base = ThemeData(colorScheme: scheme, scaffoldBackgroundColor: scheme.surface, useMaterial3: true);
    TextStyle crimson(double size, double height, FontWeight weight, [double spacing = 0]) => GoogleFonts.crimsonPro(
      fontSize: size,
      height: height / size,
      fontWeight: weight,
      letterSpacing: spacing,
      color: scheme.onSurface,
    );
    TextStyle lato(double size, double height, FontWeight weight, [double spacing = 0, Color? color]) =>
        GoogleFonts.lato(
          fontSize: size,
          height: height / size,
          fontWeight: weight,
          letterSpacing: spacing,
          color: color ?? scheme.onSurface,
          fontFeatures: const [FontFeature.tabularFigures()],
        );

    final text = base.textTheme.copyWith(
      displayLarge: crimson(36, 42, FontWeight.w600, -0.5),
      displaySmall: crimson(28, 34, FontWeight.w600, -0.25),
      headlineMedium: crimson(24, 30, FontWeight.w600, -0.2),
      headlineSmall: crimson(20, 26, FontWeight.w600),
      titleLarge: crimson(20, 26, FontWeight.w600),
      titleMedium: lato(16, 22, FontWeight.w700),
      bodyLarge: crimson(18, 28, FontWeight.w400),
      bodyMedium: lato(14, 20, FontWeight.w400, 0.1),
      labelLarge: lato(14, 20, FontWeight.w700, 0.2),
      labelMedium: lato(12, 16, FontWeight.w600, 0.3, scheme.onSurfaceVariant),
      labelSmall: lato(12, 16, FontWeight.w600, 0.3, scheme.onSurfaceVariant),
    );

    const pill = StadiumBorder();
    return base.copyWith(
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        titleTextStyle: text.displaySmall,
        iconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1, space: 1),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: scheme.onSurfaceVariant)),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: scheme.surfaceContainerHighest,
          shape: pill,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: scheme.surfaceContainerLow,
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outlineVariant),
          shape: pill,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: scheme.secondary, textStyle: text.labelMedium),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
      ),
      snackBarTheme: SnackBarThemeData(backgroundColor: scheme.inverseSurface),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHighest,
      ),
    );
  }
}
