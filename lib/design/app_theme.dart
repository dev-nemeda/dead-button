import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const _turquoise = Color(0xFF7EE3D1);

  static ThemeData forBrightness(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final seeded = ColorScheme.fromSeed(
      seedColor: _turquoise,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    // Seed generation supplies every M3 role, including fixed and inverse roles.
    final scheme = dark
        ? seeded.copyWith(
            surface: const Color(0xFF10131A),
            surfaceDim: const Color(0xFF10131A),
            surfaceBright: const Color(0xFF353D4D),
            surfaceContainerLowest: const Color(0xFF0B0E14),
            surfaceContainerLow: const Color(0xFF151923),
            surfaceContainer: const Color(0xFF191E28),
            surfaceContainerHigh: const Color(0xFF242B38),
            surfaceContainerHighest: const Color(0xFF303848),
            onSurface: const Color(0xFFF0F3F6),
            onSurfaceVariant: const Color(0xFFB9C2CF),
            primary: _turquoise,
            onPrimary: const Color(0xFF10392F),
            primaryContainer: const Color(0xFF164E44),
            onPrimaryContainer: const Color(0xFFB1F7E8),
            secondary: const Color(0xFFBAA7F5),
            onSecondary: const Color(0xFF30224E),
            secondaryContainer: const Color(0xFF40345D),
            onSecondaryContainer: const Color(0xFFE9DDFF),
            tertiary: const Color(0xFFF29B8E),
            onTertiary: const Color(0xFF521F18),
            tertiaryContainer: const Color(0xFF71372C),
            onTertiaryContainer: const Color(0xFFFFDAD3),
            error: const Color(0xFFFFB4AB),
            onError: const Color(0xFF690005),
            errorContainer: const Color(0xFF93000A),
            onErrorContainer: const Color(0xFFFFDAD6),
            outline: const Color(0xFF8993A3),
            outlineVariant: const Color(0xFF3C4657),
          )
        : seeded.copyWith(
            surface: const Color(0xFFF7F9FC),
            surfaceContainerLowest: Colors.white,
            surfaceContainerLow: const Color(0xFFF0F3F8),
            surfaceContainer: const Color(0xFFEAEFF5),
            surfaceContainerHigh: const Color(0xFFE2E8F0),
            surfaceContainerHighest: const Color(0xFFDBE2EC),
            onSurface: const Color(0xFF171D28),
            onSurfaceVariant: const Color(0xFF455163),
            primary: const Color(0xFF006B5D),
            onPrimary: Colors.white,
            primaryContainer: const Color(0xFFA4F1DF),
            onPrimaryContainer: const Color(0xFF00382F),
            secondary: const Color(0xFF65518F),
            onSecondary: Colors.white,
            secondaryContainer: const Color(0xFFEBDDFF),
            onSecondaryContainer: const Color(0xFF2D1D4F),
            tertiary: const Color(0xFF904839),
            onTertiary: Colors.white,
            tertiaryContainer: const Color(0xFFFFDAD3),
            onTertiaryContainer: const Color(0xFF542216),
            outline: const Color(0xFF687587),
            outlineVariant: const Color(0xFFBEC8D5),
          );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      fontFamily: 'Roboto',
      scaffoldBackgroundColor: scheme.surface,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        displayLarge: base.textTheme.displayLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -1.6,
        ),
        headlineLarge: base.textTheme.headlineLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: base.textTheme.bodyLarge?.copyWith(height: 1.5),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.5),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainer,
        margin: EdgeInsets.zero,
        shape: shape,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 56),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 32),
      dialogTheme: DialogThemeData(shape: shape),
    );
  }
}
