import 'package:flutter/material.dart';

/// Centralized color tokens and ThemeData definitions for Dark and Light modes.
class AppThemes {
  AppThemes._();

  // Dark Mode Palette (Original)
  static const Color amarilloPrincipal = Color(0xFFFFC107);
  static const Color fondoOscuro = Color(0xFF121212);
  static const Color colorAppBarOscuro = Color(0xFF2A2003);
  static const Color negroBoton = Color(0xFF121212);
  static const Color grisContenedor = Color(0xFF1E1E1E);
  static const Color grisTextField = Color(0xFF2C2C2C);

  // Light Mode Palette (White & Orange)
  static const Color naranjaPrincipal = Color(0xFFE88B14);
  static const Color naranjaTexto = Color(0xFFC76600);
  static const Color amarilloClaro = Color(0xFFF5B81C);
  static const Color fondoClaro = Color(0xFFF6F7F9);
  static const Color superficieClara = Colors.white;
  static const Color campoTextoClaro = Color(0xFFF1F3F5);
  static const Color textoOscuro = Color(0xFF1F2328);
  static const Color textoSecundarioClaro = Color(0xFF5F6368);
  static const Color bordeClaro = Color(0xFFDADCE0);

  /// Returns a readable text/icon accent color for primary highlights on the active theme.
  static Color accentTextColor(BuildContext context) {
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? theme.primaryColor
        : naranjaTexto;
  }

  static final ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: fondoOscuro,
    primaryColor: amarilloPrincipal,
    colorScheme: const ColorScheme.dark(
      primary: amarilloPrincipal,
      secondary: amarilloPrincipal,
      surface: grisContenedor,
      onPrimary: negroBoton,
      onSecondary: negroBoton,
      onSurface: Colors.white,
      error: Colors.redAccent,
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: colorAppBarOscuro,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: negroBoton,
        foregroundColor: amarilloPrincipal,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.0),
          side: const BorderSide(color: amarilloPrincipal, width: 1.5),
        ),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: amarilloPrincipal,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    cardTheme: CardTheme(
      elevation: 1,
      color: grisContenedor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10.0),
      ),
      margin: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
    ),
    dialogTheme: DialogTheme(
      backgroundColor: grisContenedor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      titleTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 19,
        fontWeight: FontWeight.bold,
      ),
      contentTextStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.85),
        fontSize: 15,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: grisTextField,
      hintStyle: TextStyle(color: Colors.grey[500]),
      labelStyle: TextStyle(color: amarilloPrincipal.withValues(alpha: 0.9)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: BorderSide(color: Colors.grey[700]!, width: 0.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: const BorderSide(color: amarilloPrincipal, width: 1.5),
      ),
      prefixIconColor: Colors.grey[400],
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colorAppBarOscuro,
      indicatorColor: amarilloPrincipal,
      labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(
            color: amarilloPrincipal,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          );
        }
        return TextStyle(color: Colors.grey[400], fontSize: 12);
      }),
      iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: negroBoton);
        }
        return IconThemeData(color: Colors.grey[400]);
      }),
    ),
    useMaterial3: true,
  );

  static final ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: fondoClaro,
    primaryColor: naranjaPrincipal,
    colorScheme: const ColorScheme.light(
      primary: naranjaPrincipal,
      secondary: amarilloClaro,
      surface: superficieClara,
      onPrimary: Colors.white,
      onSecondary: textoOscuro,
      onSurface: textoOscuro,
      onSurfaceVariant: textoSecundarioClaro,
      surfaceContainerHighest: campoTextoClaro,
      outline: bordeClaro,
      error: Color(0xFFD32F2F),
      onError: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: naranjaPrincipal,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
      iconTheme: IconThemeData(color: Colors.white),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: superficieClara,
        foregroundColor: naranjaTexto,
        elevation: 1,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10.0),
          side: const BorderSide(color: naranjaPrincipal, width: 1.5),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: naranjaTexto,
        side: const BorderSide(color: naranjaPrincipal, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10.0),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: naranjaTexto,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    cardTheme: CardTheme(
      elevation: 1.5,
      color: superficieClara,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.0),
        side: const BorderSide(color: Color(0xFFEAECEF), width: 1),
      ),
      margin: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 4.0),
    ),
    dialogTheme: DialogTheme(
      backgroundColor: superficieClara,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15.0)),
      titleTextStyle: const TextStyle(
        color: textoOscuro,
        fontSize: 19,
        fontWeight: FontWeight.bold,
      ),
      contentTextStyle: TextStyle(
        color: textoOscuro.withValues(alpha: 0.85),
        fontSize: 15,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: campoTextoClaro,
      hintStyle: const TextStyle(color: textoSecundarioClaro),
      labelStyle: const TextStyle(color: naranjaTexto),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10.0),
        borderSide: const BorderSide(color: bordeClaro, width: 1.0),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10.0),
        borderSide: const BorderSide(color: bordeClaro, width: 1.0),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10.0),
        borderSide: const BorderSide(color: naranjaPrincipal, width: 1.8),
      ),
      prefixIconColor: textoSecundarioClaro,
    ),
    dividerTheme: const DividerThemeData(
      color: Color(0xFFE5E7EB),
      thickness: 1,
    ),
    iconTheme: const IconThemeData(color: textoOscuro),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.selected)) {
          return naranjaPrincipal;
        }
        return null;
      }),
      checkColor: WidgetStateProperty.all(Colors.white),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: superficieClara,
      indicatorColor: naranjaPrincipal.withValues(alpha: 0.15),
      labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(
            color: naranjaTexto,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          );
        }
        return const TextStyle(color: textoSecundarioClaro, fontSize: 12);
      }),
      iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: naranjaPrincipal);
        }
        return const IconThemeData(color: textoSecundarioClaro);
      }),
    ),
    useMaterial3: true,
  );
}
