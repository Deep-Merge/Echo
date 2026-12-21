// Renders every top-level screen in dark and light themes with real fonts
// and icons. Update with: flutter test --update-goldens test/goldens
@Tags(['golden'])
library;

import 'package:echo/app/app.dart';
import 'package:echo/app/destinations.dart';
import 'package:echo/app/preferences.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_worker.dart';
import '../support/golden_support.dart';

void main() {
  setUpAll(loadGoldenFonts);

  const screens = [
    Destination.today,
    Destination.library,
    Destination.studio,
    Destination.review,
    Destination.progress,
    Destination.settings,
    Destination.gallery,
  ];

  for (final theme in [ThemePreference.dark, ThemePreference.light]) {
    for (final d in screens) {
      testWidgets('${d.name} · ${theme.name}', (tester) async {
        tester.view.physicalSize = Size(1440, d == Destination.gallery ? 1500 : 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(ProviderScope(
          // No native engine in widget tests: devices and playback are fakes.
          overrides: await appOverrides(TestData(), theme: theme.name),
          child: EchoApp(initialLocation: d.path),
        ));
        if (d == Destination.gallery) {
          // Live demos (pulsing dot, level meter) never settle; capture a moment.
          await tester.pump(const Duration(milliseconds: 600));
          await tester.pump(const Duration(milliseconds: 100));
        } else {
          await tester.pumpAndSettle();
        }
        await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/${d.name}_${theme.name}.png'));
        await unmountApp(tester);
      });
    }
  }

  // Windows "Make text bigger" goes up to 200 %. Layouts must not overflow.
  for (final d in [Destination.today, Destination.library, Destination.settings, Destination.studio]) {
    testWidgets('${d.name} · dark · text 200%', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(ProviderScope(
        overrides: await appOverrides(TestData()),
        child: EchoApp(initialLocation: d.path),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/${d.name}_dark_text200.png'));
      await unmountApp(tester);
    });
  }

  // Interactive states of the audio settings.
  Future<void> pumpSettings(WidgetTester tester, {Map<String, Object> prefs = const {}, String? apiKey}) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: await appOverrides(TestData(), prefs: prefs, apiKey: apiKey),
      child: EchoApp(initialLocation: Destination.settings.path),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('settings · device menu open', (tester) async {
    await pumpSettings(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Microphone: ')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/settings_device_menu_dark.png'));
    await unmountApp(tester);
  });

  testWidgets('settings · microphone check and Bluetooth hint', (tester) async {
    await pumpSettings(tester, prefs: {'audio.input': 'in-bt'});
    await tester.tap(find.text('Test'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/settings_mic_check_dark.png'));
    await tester.tap(find.text('Stop'));
    await tester.pump(const Duration(milliseconds: 300));
    await unmountApp(tester);
  });

  testWidgets('settings · models, downloading the missing aligner', (tester) async {
    ScriptedWorker.installedModels
      ..clear()
      ..addAll(['whisper-small.en', 'wespeaker-resnet34']);
    addTearDown(() => ScriptedWorker.installedModels
      ..clear()
      ..addAll(['whisper-small.en', 'charsiu-en-fc10ms', 'wespeaker-resnet34']));
    await pumpSettings(tester);
    await tester.scrollUntilVisible(find.text('Word and sound timing'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Letter timing (alternative aligner, evaluation only)', findRichText: true), findsNothing);
    expect(find.text('Needed to import lessons.'), findsOneWidget);
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/settings_models_dark.png'));

    await tester.tap(find.widgetWithText(Semantics, 'Download').first);
    await tester.pumpAndSettle();
    expect(ScriptedWorker.calls, contains('download charsiu-en-fc10ms'));
    expect(find.text('Needed to import lessons.'), findsNothing);
    expect(find.text('Installed'), findsNWidgets(3));
    await tester.pump(const Duration(seconds: 5)); // toast
    await unmountApp(tester);
  });

  testWidgets('settings · writing help, a key saved', (tester) async {
    await pumpSettings(tester, apiKey: 'sk-ant-api03-0123456789abcdef-WXYZ');
    await tester.scrollUntilVisible(find.text('Anthropic API key'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Saved: sk-ant-…WXYZ'), findsOneWidget, reason: 'never the whole key');
    expect(find.text('Remove'), findsOneWidget);
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/settings_writing_dark.png'));
    await unmountApp(tester);
  });
}
