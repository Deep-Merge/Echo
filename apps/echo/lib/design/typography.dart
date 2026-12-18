import 'package:flutter/painting.dart';

import 'tokens.dart';

/// Type scale (Implementation Plan §2.3). Fonts are bundled (SIL OFL):
/// Fraunces for display, Inter for UI and transcript, JetBrains Mono for
/// numbers and timings.
class EchoType {
  EchoType(EchoPalette p)
    : display = TextStyle(
        fontFamily: 'Fraunces',
        fontSize: 40,
        height: 48 / 40,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.6,
        color: p.textPrimary,
      ),
      displaySmall = TextStyle(
        fontFamily: 'Fraunces',
        fontSize: 28,
        height: 36 / 28,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        color: p.textPrimary,
      ),
      transcript = TextStyle(
        fontFamily: 'Inter',
        fontSize: 30,
        height: 40 / 30,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.4,
        color: p.textPrimary,
      ),
      title = TextStyle(
        fontFamily: 'Inter',
        fontSize: 20,
        height: 28 / 20,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: p.textPrimary,
      ),
      heading = TextStyle(
        fontFamily: 'Inter',
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w600,
        color: p.textPrimary,
      ),
      body = TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        height: 22 / 14,
        fontWeight: FontWeight.w400,
        color: p.textPrimary,
      ),
      bodySecondary = TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        height: 22 / 14,
        fontWeight: FontWeight.w400,
        color: p.textSecondary,
      ),
      label = TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w500,
        color: p.textPrimary,
      ),
      caption = TextStyle(
        fontFamily: 'Inter',
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        color: p.textSecondary,
      ),
      overline = TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        height: 16 / 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.9,
        color: p.textTertiary,
      ),
      mono = TextStyle(
        fontFamily: 'JetBrains Mono',
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w400,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: p.textSecondary,
      );

  final TextStyle display;
  final TextStyle displaySmall;
  final TextStyle transcript;
  final TextStyle title;
  final TextStyle heading;
  final TextStyle body;
  final TextStyle bodySecondary;
  final TextStyle label;
  final TextStyle caption;

  /// Uppercase section labels ("TODAY'S PLAN").
  final TextStyle overline;
  final TextStyle mono;
}
