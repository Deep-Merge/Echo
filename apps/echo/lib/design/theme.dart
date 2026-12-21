import 'package:flutter/material.dart';

import 'tokens.dart';
import 'typography.dart';

/// Echo theme data available to every widget via `context.echo`.
class EchoTheme extends ThemeExtension<EchoTheme> {
  EchoTheme(this.palette, {this.reduceMotion = false})
    : text = EchoType(palette);

  final EchoPalette palette;
  final EchoType text;
  final bool reduceMotion;

  /// Motion duration respecting the reduce-motion preference.
  Duration motion(Duration d) => reduceMotion ? Duration.zero : d;

  @override
  EchoTheme copyWith({EchoPalette? palette, bool? reduceMotion}) => EchoTheme(
    palette ?? this.palette,
    reduceMotion: reduceMotion ?? this.reduceMotion,
  );

  @override
  EchoTheme lerp(EchoTheme? other, double t) =>
      t < 0.5 ? this : (other ?? this);
}

extension EchoThemeContext on BuildContext {
  EchoTheme get echo => Theme.of(this).extension<EchoTheme>()!;

  /// A control height that grows with the Windows text size, so labels never clip.
  double scaled(double height) => MediaQuery.textScalerOf(this).scale(height);

  /// A phone held upright (narrower than [Layout.compactBreakpoint]): bottom
  /// tabs instead of the rail, one column, the Studio's own phone layout.
  bool get compact => MediaQuery.sizeOf(this).width < Layout.compactBreakpoint;
}

ThemeData buildEchoThemeData(EchoPalette p, {bool reduceMotion = false}) {
  final echo = EchoTheme(p, reduceMotion: reduceMotion);
  final base = ThemeData(
    brightness: p.brightness,
    useMaterial3: true,
    fontFamily: 'Inter',
    visualDensity: VisualDensity.standard,
  );
  return base.copyWith(
    extensions: [echo],
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: p.bgRaised,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: p.surface2,
    focusColor: p.focusRing.withValues(alpha: 0.18),
    dividerColor: p.lineSubtle,
    colorScheme: ColorScheme(
      brightness: p.brightness,
      primary: p.reference,
      onPrimary: p.onAccent,
      secondary: p.learner,
      onSecondary: p.onAccent,
      error: p.record,
      onError: p.onAccent,
      surface: p.surface1,
      onSurface: p.textPrimary,
      surfaceContainerHighest: p.surface2,
      outline: p.lineStrong,
      outlineVariant: p.lineSubtle,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: 'Inter',
      bodyColor: p.textPrimary,
      displayColor: p.textPrimary,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.reference,
      selectionColor: p.referenceSoft,
      selectionHandleColor: p.reference,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll(6),
      radius: const Radius.circular(3),
      thumbColor: WidgetStatePropertyAll(p.lineStrong),
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 450),
      decoration: BoxDecoration(
        color: p.surface3,
        borderRadius: Radii.input,
        border: Border.all(color: p.lineStrong),
      ),
      textStyle: echo.text.caption.copyWith(color: p.textPrimary),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.windows: FadeForwardsPageTransitionsBuilder()},
    ),
  );
}
