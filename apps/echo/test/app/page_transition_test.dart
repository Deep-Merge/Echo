// Switching screens: the page being left must clear at once, and the new
// one fade in over it, never two full pages on top of each other.
import 'package:echo/app/app.dart';
import 'package:echo/app/destinations.dart';
import 'package:echo/features/editor/editor_page.dart';
import 'package:echo/features/library/library_page.dart';
import 'package:echo/features/settings/settings_page.dart';
import 'package:echo/features/today/today_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/golden_support.dart';

/// Product of every fade between [finder] and the root; 0 when not built.
double opacityOf(WidgetTester tester, Finder finder) {
  if (finder.evaluate().isEmpty) return 0;
  var o = 1.0;
  finder.evaluate().first.visitAncestorElements((e) {
    final w = e.widget;
    if (w is FadeTransition) o *= w.opacity.value;
    if (w is Opacity) o *= w.opacity;
    return true;
  });
  return o;
}

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('the page being left clears before the new one settles in', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: await appOverrides(TestData()),
        child: EchoApp(initialLocation: Destination.today.path),
      ),
    );
    await tester.pumpAndSettle();
    final today = find.byType(TodayPage), settings = find.byType(SettingsPage);
    expect(opacityOf(tester, today), 1);

    GoRouter.of(tester.element(today)).go(Destination.settings.path);
    await tester.pump();
    final trace = <String>[];
    for (var ms = 0; ms <= 400; ms += 20) {
      trace.add('$ms ms: old ${opacityOf(tester, today).toStringAsFixed(2)}, new ${opacityOf(tester, settings).toStringAsFixed(2)}');
      if (ms == 60) {
        expect(opacityOf(tester, today), lessThan(0.05), reason: trace.join('\n'));
      }
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
    expect(today, findsNothing);
    expect(opacityOf(tester, settings), 1);
    await unmountApp(tester);
  });

  testWidgets('going back: the closing page clears, then the one beneath fades in', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: await appOverrides(TestData()),
        child: EchoApp(initialLocation: '${Destination.library.path}/none/edit'),
      ),
    );
    await tester.pumpAndSettle();
    final library = find.byType(LibraryPage), editor = find.byType(EditorPage);
    expect(opacityOf(tester, editor), 1);

    GoRouter.of(tester.element(editor)).go(Destination.library.path);
    await tester.pump();
    final trace = <(double, double)>[];
    for (var ms = 0; ms <= 240; ms += 20) {
      trace.add((opacityOf(tester, editor), opacityOf(tester, library)));
      await tester.pump(const Duration(milliseconds: 20));
    }
    final text = [for (final (i, (e, l)) in trace.indexed) '${i * 20} ms: closing $e, beneath $l'].join('\n');
    // Never both visible: whenever the page beneath shows, the closing one is gone.
    for (final (e, l) in trace) {
      expect(e < 0.05 || l < 0.05, isTrue, reason: text);
    }
    expect(trace[5].$1, lessThan(0.05), reason: text); // closed within 100 ms
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    expect(opacityOf(tester, library), 1);
    await unmountApp(tester);
  });
}
