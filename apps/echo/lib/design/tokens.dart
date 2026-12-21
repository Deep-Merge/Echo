import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart' show Brightness;

/// Echo "Quiet Studio" design tokens (Implementation Plan §2).
///
/// Every color in the app comes from an [EchoPalette]; widgets never use raw
/// hex values. Lavender always means the reference speaker, peach always means
/// the learner.
class EchoPalette {
  const EchoPalette({
    required this.brightness,
    required this.bgBase,
    required this.bgRaised,
    required this.surface1,
    required this.surface2,
    required this.surface3,
    required this.lineSubtle,
    required this.lineStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.reference,
    required this.referenceSoft,
    required this.learner,
    required this.learnerSoft,
    required this.record,
    required this.success,
    required this.caution,
    required this.focusRing,
    required this.onAccent,
    required this.scrim,
  });

  final Brightness brightness;
  final Color bgBase;
  final Color bgRaised;
  final Color surface1;
  final Color surface2;
  final Color surface3;
  final Color lineSubtle;
  final Color lineStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  /// Reference speaker (solid line).
  final Color reference;
  final Color referenceSoft;

  /// Learner (dashed line).
  final Color learner;
  final Color learnerSoft;

  /// Used only while recording.
  final Color record;
  final Color success;
  final Color caution;
  final Color focusRing;

  /// Text/icons placed on a reference or learner fill.
  final Color onAccent;
  final Color scrim;

  bool get isDark => brightness == Brightness.dark;

  static const dark = EchoPalette(
    brightness: Brightness.dark,
    bgBase: Color(0xFF0D0F14),
    bgRaised: Color(0xFF13161D),
    surface1: Color(0xFF181B23),
    surface2: Color(0xFF20242E),
    surface3: Color(0xFF2A2F3B),
    lineSubtle: Color(0xFF262A35),
    lineStrong: Color(0xFF363B48),
    textPrimary: Color(0xFFF5F4F0),
    textSecondary: Color(0xFFA3A5AE),
    textTertiary: Color(0xFF7A7D88),
    reference: Color(0xFFA99BFF),
    referenceSoft: Color(0x29A99BFF),
    learner: Color(0xFFFFAD87),
    learnerSoft: Color(0x29FFAD87),
    record: Color(0xFFFF5C5C),
    success: Color(0xFF7ED9B5),
    caution: Color(0xFFF2C66D),
    focusRing: Color(0xFFC9C0FF),
    onAccent: Color(0xFF0D0F14),
    scrim: Color(0xB30D0F14),
  );

  static const light = EchoPalette(
    brightness: Brightness.light,
    bgBase: Color(0xFFF7F6F2),
    bgRaised: Color(0xFFFBFAF7),
    surface1: Color(0xFFFFFFFF),
    surface2: Color(0xFFF0EFEA),
    surface3: Color(0xFFE6E4DD),
    lineSubtle: Color(0xFFE4E2DB),
    lineStrong: Color(0xFFD2CFC6),
    textPrimary: Color(0xFF14161C),
    textSecondary: Color(0xFF5C5F69),
    textTertiary: Color(0xFF767983),
    reference: Color(0xFF6B5BE0),
    referenceSoft: Color(0x1F6B5BE0),
    learner: Color(0xFFB9512A),
    learnerSoft: Color(0x1FD9663A),
    record: Color(0xFFD83A3A),
    success: Color(0xFF1F8A63),
    caution: Color(0xFF9A6A0E),
    focusRing: Color(0xFF4B3BD0),
    onAccent: Color(0xFFFFFFFF),
    scrim: Color(0x6614161C),
  );
}

/// 4 px spacing grid.
abstract final class Space {
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 24;
  static const double x6 = 32;
  static const double x7 = 48;
  static const double x8 = 64;
}

abstract final class Radii {
  static const input = BorderRadius.all(Radius.circular(6));
  static const card = BorderRadius.all(Radius.circular(10));
  static const dialog = BorderRadius.all(Radius.circular(14));
  static const pill = BorderRadius.all(Radius.circular(999));
}

/// Motion: short, purposeful, never bouncy.
abstract final class Motion {
  static const fast = Duration(milliseconds: 120);
  static const medium = Duration(milliseconds: 200);
  static const slow = Duration(milliseconds: 320);
  static const standard = Cubic(0.2, 0, 0, 1);
  static const exit = Cubic(0.3, 0, 1, 1);
}

/// Shell dimensions.
abstract final class Layout {
  static const double titleBarHeight = 40;
  static const double railExpanded = 216;
  static const double railCollapsed = 64;
  static const double railBreakpoint = 1280;
  static const double minWindowWidth = 1100;
  static const double minWindowHeight = 720;
  static const double compactBreakpoint = 600;
  static const double mobileNavHeight = 64;
}
