import 'package:flutter/material.dart';

/// Paleta de HuellaCero Food (la misma de la versión Compose).
class HuellaColores {
  HuellaColores._();

  static const Color forest = Color(0xFF174E3B);
  static const Color leaf = Color(0xFFD5ED98);
  static const Color ink = Color(0xFF1D3027);
  static const Color muted = Color(0xFF63746A);
  static const Color canvas = Color(0xFFF6F8F2);
  static const Color line = Color(0xFFE0E7DE);
  static const Color mint = Color(0xFFEAF2E7);
}

class HuellaTheme {
  HuellaTheme._();

  static ThemeData claro() {
    const esquema = ColorScheme.light(
      primary: HuellaColores.forest,
      onPrimary: Colors.white,
      primaryContainer: HuellaColores.leaf,
      onPrimaryContainer: HuellaColores.forest,
      secondary: Color(0xFF547A3C),
      secondaryContainer: HuellaColores.mint,
      onSecondaryContainer: HuellaColores.forest,
      surface: Colors.white,
      onSurface: HuellaColores.ink,
      surfaceContainerHighest: HuellaColores.mint,
      onSurfaceVariant: HuellaColores.muted,
      outline: Color(0xFF839286),
      outlineVariant: HuellaColores.line,
      error: Color(0xFFB33C32),
      errorContainer: Color(0xFFFFECE8),
      onErrorContainer: Color(0xFF822D25),
    );

    TextStyle estilo(double tamano, double altura, FontWeight peso, {double espaciado = 0}) =>
        TextStyle(fontSize: tamano, height: altura / tamano, fontWeight: peso, letterSpacing: espaciado);

    final tipografia = TextTheme(
      headlineLarge: estilo(32, 37, FontWeight.bold, espaciado: -0.8),
      headlineMedium: estilo(28, 34, FontWeight.bold, espaciado: -0.5),
      headlineSmall: estilo(24, 30, FontWeight.bold, espaciado: -0.4),
      titleLarge: estilo(21, 28, FontWeight.bold),
      titleMedium: estilo(17, 24, FontWeight.w600),
      titleSmall: estilo(14, 20, FontWeight.w600),
      bodyLarge: estilo(16, 24, FontWeight.normal),
      bodyMedium: estilo(14, 21, FontWeight.normal),
      bodySmall: estilo(12, 18, FontWeight.normal),
      labelLarge: estilo(14, 20, FontWeight.w600),
      labelMedium: estilo(12, 18, FontWeight.w500),
      labelSmall: estilo(10, 14, FontWeight.w600, espaciado: 0.6),
    ).apply(bodyColor: HuellaColores.ink, displayColor: HuellaColores.ink);

    return ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      scaffoldBackgroundColor: HuellaColores.canvas,
      textTheme: tipografia,
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: HuellaColores.leaf,
        labelTextStyle: WidgetStateProperty.all(tipografia.labelMedium),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: HuellaColores.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: HuellaColores.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: HuellaColores.forest, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: const BorderSide(color: HuellaColores.line),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}
