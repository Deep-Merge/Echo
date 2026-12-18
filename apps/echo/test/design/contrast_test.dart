import 'dart:math' as math;

import 'package:echo/design/tokens.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG 2.x contrast ratio.
double contrast(Color a, Color b) {
  double lum(Color c) {
    double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
  }

  final la = lum(a), lb = lum(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final p in [EchoPalette.dark, EchoPalette.light]) {
    final name = p.isDark ? 'dark' : 'light';
    final backgrounds = {'bgBase': p.bgBase, 'bgRaised': p.bgRaised, 'surface1': p.surface1, 'surface2': p.surface2};

    group('$name palette', () {
      // Body text: AA 4.5:1 on every surface.
      for (final fg in {'textPrimary': p.textPrimary, 'textSecondary': p.textSecondary}.entries) {
        for (final bg in backgrounds.entries) {
          test('${fg.key} on ${bg.key} ≥ 4.5', () {
            expect(contrast(fg.value, bg.value), greaterThanOrEqualTo(4.5));
          });
        }
      }
      // Tertiary text is used for hints and captions only: AA large 3:1.
      for (final bg in backgrounds.entries) {
        test('textTertiary on ${bg.key} ≥ 3.0', () {
          expect(contrast(p.textTertiary, bg.value), greaterThanOrEqualTo(3.0));
        });
      }
      // Voice colors are used as text, curves and fills: non-text 3:1 minimum.
      for (final fg in {'reference': p.reference, 'learner': p.learner, 'record': p.record, 'success': p.success, 'caution': p.caution, 'focusRing': p.focusRing}.entries) {
        test('${fg.key} on surface1 ≥ 3.0', () {
          expect(contrast(fg.value, p.surface1), greaterThanOrEqualTo(3.0));
        });
      }
      // Labels on accent fills (primary/learner buttons).
      test('onAccent on reference ≥ 4.5', () => expect(contrast(p.onAccent, p.reference), greaterThanOrEqualTo(4.5)));
      test('onAccent on learner ≥ 4.5', () => expect(contrast(p.onAccent, p.learner), greaterThanOrEqualTo(4.5)));
    });
  }
}
