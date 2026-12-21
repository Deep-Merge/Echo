// Studio after a take, in dark and light, and with enlarged text in a narrow
// window. Update with: flutter test --update-goldens test/goldens
@Tags(['golden'])
library;

import 'package:echo/app/app.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/studio_test.dart' show fallingMorning, key, pumpStudio, settleRound;
import '../support/golden_support.dart';

void main() {
  setUpAll(loadGoldenFonts);

  for (final theme in ['dark', 'light']) {
    testWidgets('studio · coached take · $theme', (tester) async {
      await pumpStudio(tester, take: fallingMorning, theme: theme);
      await key(tester, LogicalKeyboardKey.enter);
      await settleRound(tester);
      await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/studio_coach_$theme.png'));
      await unmountApp(tester);
    });
  }

  testWidgets('studio · timing view, large text, narrow window', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpStudio(tester, take: fallingMorning, size: const Size(1100, 800));
    await key(tester, LogicalKeyboardKey.keyR);
    await settleRound(tester);
    await key(tester, LogicalKeyboardKey.keyS);
    await tester.pumpAndSettle();
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/studio_timing_large_text_dark.png'));
    await unmountApp(tester);
  });
}
