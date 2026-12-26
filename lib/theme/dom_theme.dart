import 'package:flutter/material.dart';

class DomColors {
  static const paper = Color(0xFFF6F1E7);
  static const card = Color(0xFFFFFDF8);
  static const ink = Color(0xFF202A33);
  static const muted = Color(0xFF56606A);
  static const blue = Color(0xFF1D4E89);
  static const blueDark = Color(0xFF163C6B);
  static const error = Color(0xFF9B2C1C);
  static const warning = Color(0xFF7A4B00);
  static const success = Color(0xFF2C6138);
  static const grid = Color(0xFFE9E0CF);
  static const border = Color(0xFFCFC3AD);
  static const bedroom = Color(0xFFE3EBF5);
  static const kitchen = Color(0xFFF8E8C4);
  static const bathroom = Color(0xFFD6ECE8);
  static const hall = Color(0xFFEDE6D8);
  static const warningBg = Color(0xFFFFF0C9);
  static const errorBg = Color(0xFFFBE6E1);
  static const successBg = Color(0xFFE3F0E2);
}

ThemeData buildDomTheme() {
  const scheme = ColorScheme.light(
    primary: DomColors.blue,
    onPrimary: Colors.white,
    secondary: DomColors.blueDark,
    surface: DomColors.card,
    onSurface: DomColors.ink,
    error: DomColors.error,
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Golos Text',
    colorScheme: scheme,
    scaffoldBackgroundColor: DomColors.paper,
    canvasColor: DomColors.paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: DomColors.paper,
      foregroundColor: DomColors.ink,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Golos Text',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: DomColors.ink,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: DomColors.blue,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFFD9D3C6),
        disabledForegroundColor: DomColors.muted,
        textStyle: const TextStyle(
          fontFamily: 'Golos Text',
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: DomColors.ink,
        side: const BorderSide(color: DomColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: DomColors.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: DomColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: DomColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: DomColors.blue, width: 1.6),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: DomColors.ink,
      contentTextStyle: TextStyle(
        fontFamily: 'Golos Text',
        color: Colors.white,
      ),
    ),
  );
}
