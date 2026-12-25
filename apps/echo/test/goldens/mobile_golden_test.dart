// Echo on a phone (412 × 915 dp, portrait). Update with:
// flutter test --update-goldens test/goldens
@Tags(['golden'])
library;

import 'package:echo/app/app.dart';
import 'package:echo/features/library/library_data.dart';
import 'package:echo/link/link_client.dart';
import 'package:echo/link/phone_link.dart';
import 'package:echo/platform/device.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/studio_test.dart' show fallingMorning, key, pumpStudio, settleRound;
import '../support/golden_support.dart';
import 'lesson_screens_golden_test.dart' show seedLibrary;

const phone = Size(412, 915);

Future<void> pumpPhone(WidgetTester tester, String location, {String theme = 'dark', Future<void> Function(TestData)? seed}) async {
  tester.view.physicalSize = phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final data = TestData();
  if (seed != null) await seed(data);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...await appOverrides(data, theme: theme),
        isPhoneProvider.overrideWithValue(true),
        pcDiscoveryProvider.overrideWithValue(() async => const [FoundPc('DESK-PC', '192.168.1.20', 47821)]),
        coverContourProvider.overrideWith((ref, path) async => sampleContour(path.hashCode)),
      ],
      child: EchoApp(initialLocation: location),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadGoldenFonts);

  for (final theme in ['dark', 'light']) {
    for (final (name, path) in [('today', '/today'), ('library', '/library'), ('review', '/review'), ('progress', '/progress'), ('link', '/link'), ('settings', '/settings')]) {
      testWidgets('phone · $name · $theme', (tester) async {
        await pumpPhone(tester, path, theme: theme, seed: name == 'library' ? (d) => seedLibrary(d.db) : null);
        await expectLater(find.byType(EchoApp), matchesGoldenFile('mobile/${name}_$theme.png'));
        await unmountApp(tester);
      });
    }

    testWidgets('phone · studio · $theme', (tester) async {
      await pumpStudio(tester, take: fallingMorning, theme: theme, size: phone, extra: [isPhoneProvider.overrideWithValue(true)]);
      await expectLater(find.byType(EchoApp), matchesGoldenFile('mobile/studio_$theme.png'));
      await unmountApp(tester);
    });

    testWidgets('phone · studio after a take · $theme', (tester) async {
      await pumpStudio(tester, take: fallingMorning, theme: theme, size: phone, extra: [isPhoneProvider.overrideWithValue(true)]);
      await key(tester, LogicalKeyboardKey.enter);
      await settleRound(tester);
      await expectLater(find.byType(EchoApp), matchesGoldenFile('mobile/studio_take_$theme.png'));
      await tester.tap(find.textContaining("the speaker's voice rose", findRichText: true));
      await tester.pumpAndSettle();
      await expectLater(find.byType(EchoApp), matchesGoldenFile('mobile/studio_assessment_$theme.png'));
      await unmountApp(tester);
    });

    testWidgets('phone · studio settings · $theme', (tester) async {
      await pumpStudio(tester, take: fallingMorning, theme: theme, size: phone, extra: [isPhoneProvider.overrideWithValue(true)]);
      await tester.tap(find.byTooltip('Practice settings'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(EchoApp), matchesGoldenFile('mobile/studio_settings_$theme.png'));
      await unmountApp(tester);
    });
  }
}
