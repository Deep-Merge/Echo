// Renders every top-level screen in dark and light themes with real fonts
// and icons. Update with: flutter test --update-goldens test/goldens
@Tags(['golden'])
library;

import 'package:echo/app/app.dart';
import 'package:echo/app/destinations.dart';
import 'package:echo/app/preferences.dart';
import 'package:echo/platform/audio_backend.dart';
import 'package:echo/platform/engine_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_audio_backend.dart';

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> assets) async {
    final loader = FontLoader(name);
    for (final a in assets) {
      loader.addFont(rootBundle.load(a));
    }
    await loader.load();
  }

  await family('Inter', [for (final w in [400, 500, 600, 700]) 'assets/fonts/inter-$w.ttf']);
  await family('Fraunces', ['assets/fonts/fraunces-500.ttf', 'assets/fonts/fraunces-600.ttf']);
  await family('JetBrains Mono', ['assets/fonts/jetbrains-mono-400.ttf', 'assets/fonts/jetbrains-mono-500.ttf']);
  await family('packages/lucide_icons_flutter/Lucide', ['packages/lucide_icons_flutter/assets/lucide.ttf']);
  await family('packages/lucide_icons_flutter/Lucide600',
      ['packages/lucide_icons_flutter/assets/build_font/LucideVariable-w600.ttf']);
}

void main() {
  setUpAll(_loadFonts);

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

        SharedPreferences.setMockInitialValues({'appearance.theme': theme.name});
        final prefs = await SharedPreferences.getInstance();
        await tester.pumpWidget(ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            // No native engine in widget tests: devices come from a fake.
            engineErrorProvider.overrideWithValue(null),
            audioBackendProvider.overrideWithValue(FakeAudioBackend()),
          ],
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

      SharedPreferences.setMockInitialValues({'appearance.theme': 'dark'});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          engineErrorProvider.overrideWithValue(null),
          audioBackendProvider.overrideWithValue(FakeAudioBackend()),
        ],
        child: EchoApp(initialLocation: d.path),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/${d.name}_dark_text200.png'));
    });
  }

  // Interactive states of the audio settings.
  Future<void> pumpSettings(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'appearance.theme': 'dark', ...prefs});
    final sp = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        engineErrorProvider.overrideWithValue(null),
        audioBackendProvider.overrideWithValue(FakeAudioBackend()),
      ],
      child: EchoApp(initialLocation: Destination.settings.path),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('settings · device menu open', (tester) async {
    await pumpSettings(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Microphone: ')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/settings_device_menu_dark.png'));
  });

  testWidgets('settings · microphone check and Bluetooth hint', (tester) async {
    await pumpSettings(tester, prefs: {'audio.input': 'in-bt'});
    await tester.tap(find.text('Test'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/settings_mic_check_dark.png'));
    await tester.tap(find.text('Stop'));
    await tester.pump(const Duration(milliseconds: 300));
  });
}
