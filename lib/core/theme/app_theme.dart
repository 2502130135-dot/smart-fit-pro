import 'package:flutter/material.dart';

/// Paletas de color que el usuario puede elegir en "Apariencia".
enum AppPalette { naranja, morado, rosa, verde, azul }

extension AppPaletteX on AppPalette {
  String get label => switch (this) {
        AppPalette.naranja => 'Naranja navideño',
        AppPalette.morado => 'Morado',
        AppPalette.rosa => 'Rosa',
        AppPalette.verde => 'Verde',
        AppPalette.azul => 'Azul',
      };

  Color get base => switch (this) {
        AppPalette.naranja => const Color(0xFFFF7A00),
        AppPalette.morado => const Color(0xFF8B5CF6),
        AppPalette.rosa => const Color(0xFFFF4FA3),
        AppPalette.verde => const Color(0xFF22C55E),
        AppPalette.azul => const Color(0xFF3B82F6),
      };

  Color get light => switch (this) {
        AppPalette.naranja => const Color(0xFFFF9A2E),
        AppPalette.morado => const Color(0xFFA78BFA),
        AppPalette.rosa => const Color(0xFFFF85C0),
        AppPalette.verde => const Color(0xFF4ADE80),
        AppPalette.azul => const Color(0xFF60A5FA),
      };

  Color get dark => switch (this) {
        AppPalette.naranja => const Color(0xFFE85D00),
        AppPalette.morado => const Color(0xFF6D28D9),
        AppPalette.rosa => const Color(0xFFDB2777),
        AppPalette.verde => const Color(0xFF15803D),
        AppPalette.azul => const Color(0xFF1D4ED8),
      };

  /// Tinte oscuro para fondos (resplandor detrás del contenido).
  Color get glow => Color.lerp(const Color(0xFF050707), base, 0.14)!;

  static AppPalette parse(String? v) => AppPalette.values.firstWhere(
        (e) => e.name == v,
        orElse: () => AppPalette.naranja,
      );
}

/// Colores de la app. El color de acento (`accent`) depende de la paleta elegida,
/// por eso es un getter y NO una constante.
class AppColors {
  AppColors._();

  /// Paleta activa (la cambia SettingsController).
  static AppPalette palette = AppPalette.naranja;

  static Color get accent => palette.base;
  static Color get accentLight => palette.light;
  static Color get accentDark => palette.dark;
  static Color get glow => palette.glow;

  static LinearGradient get accentGradient => LinearGradient(
        colors: [accentLight, accent, accentDark],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );

  static const Color background = Color(0xFF050707);
  static const Color surface = Color(0xFF121316);
  static const Color surfaceHigh = Color(0xFF1B1C20);
  static const Color border = Color(0xFF34353B);
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xFFB4B6BD);
  static const Color success = Color(0xFF2ECC71);
  static const Color danger = Color(0xFFFF4D4F);
  static const Color warning = Color(0xFFFFC233);
  static const Color christmasRed = Color(0xFFD62828);
  static const Color walk = Color(0xFF39A0FF);
}

class AppTheme {
  AppTheme._();

  static ThemeData build(AppPalette palette) {
    final accent = palette.base;
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: base.colorScheme.copyWith(
        primary: accent,
        secondary: palette.light,
        surface: AppColors.surface,
        error: AppColors.danger,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceHigh,
        contentTextStyle: TextStyle(color: Colors.white),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.textSecondary),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? accent : AppColors.surfaceHigh),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        thumbColor: accent,
        inactiveTrackColor: AppColors.surfaceHigh,
        overlayColor: accent.withValues(alpha: 0.2),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: accent.withValues(alpha: 0.18),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? accent : AppColors.textSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected) ? accent : AppColors.textSecondary,
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: accent,
        selectionHandleColor: accent,
        selectionColor: accent.withValues(alpha: 0.35),
      ),
    );
  }
}
