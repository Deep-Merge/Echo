import 'package:flutter/material.dart';

/// Visual system from spec §05.
abstract final class EchoColors {
  static const background = Color(0xFF0D0F14);
  static const surface = Color(0xFF181B23);
  static const text = Color(0xFFF5F4F0);
  static const muted = Color(0xFF9A9CA6);
  static const grid = Color(0xFF2A2E3A);

  /// Reference speaker: solid lavender.
  static const reference = Color(0xFFA99BFF);

  /// Learner: dashed peach.
  static const learner = Color(0xFFFFAD87);
  static const recording = Color(0xFFFF5C5C);
}

ThemeData buildEchoTheme() {
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: EchoColors.background,
    colorScheme: base.colorScheme.copyWith(
      surface: EchoColors.surface,
      primary: EchoColors.reference,
      secondary: EchoColors.learner,
      onSurface: EchoColors.text,
    ),
    cardTheme: const CardThemeData(
      color: EchoColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: EchoColors.text,
      displayColor: EchoColors.text,
    ),
  );
}
