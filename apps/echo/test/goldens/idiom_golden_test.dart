import 'dart:convert';

import 'package:echo/app/app.dart';
import 'package:echo/data/lessons/idiom_set.dart';
import 'package:echo/platform/device.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/idiom_set_test.dart' show pumpIdioms;
import '../features/studio_test.dart' show pumpStudio;
import '../support/golden_support.dart';

/// A set being written: two idioms filled in, a third just started.
final _draft = jsonEncode(
  const IdiomSet(
    title: 'Interview: teamwork',
    voice: 'af_heart',
    idioms: [
      Idiom(phrase: 'touch base', meaning: 'make brief contact', examples: ['I just wanted to touch base and see if you had a chance to review the latest version.', 'Let’s touch base next week.']),
      Idiom(phrase: 'hit the ground running', meaning: 'start fast and well', examples: ['I’m ready to hit the ground running on day one.']),
      Idiom(phrase: 'on the same page'),
    ],
  ).toJson(),
);

void main() {
  setUpAll(loadGoldenFonts);

  for (final theme in ['dark', 'light']) {
    testWidgets('idiom set · $theme', (tester) async {
      await pumpIdioms(tester, theme: theme, prefs: {'idioms.draft': _draft});
      await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/idiom_set_$theme.png'));
      await unmountApp(tester);
    });

    testWidgets('studio · idiom lesson · $theme', (tester) async {
      await pumpStudio(tester, theme: theme, idioms: true);
      await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/studio_idioms_$theme.png'));
      await unmountApp(tester);
    });
  }

  testWidgets('idiom set · phone', (tester) async {
    await pumpIdioms(tester, size: const Size(412, 915), prefs: {'idioms.draft': _draft}, extra: [isPhoneProvider.overrideWithValue(true)]);
    await expectLater(find.byType(EchoApp), matchesGoldenFile('mobile/idiom_set_dark.png'));
    await unmountApp(tester);
  });

  testWidgets('studio · idiom lesson · phone', (tester) async {
    await pumpStudio(tester, size: const Size(412, 915), idioms: true, extra: [isPhoneProvider.overrideWithValue(true)]);
    await expectLater(find.byType(EchoApp), matchesGoldenFile('mobile/studio_idioms_dark.png'));
    await unmountApp(tester);
  });

  const answer = '''```
on the same page = agreeing on the plan
Before we start, I like to make sure everyone's on the same page.
We got on the same page with a short kickoff call.
```''';

  testWidgets('idiom set · write with AI', (tester) async {
    await pumpIdioms(tester, prefs: {'idioms.draft': _draft, 'idioms.about': 'Product designer, interviewing for senior roles'});
    await tester.tap(find.text('Write with AI'));
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of: find.bySemanticsLabel('Idioms as text'), matching: find.byType(EditableText)), answer);
    await tester.pumpAndSettle();
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/idiom_write_ai_dark.png'));
    await unmountApp(tester);
  });

  testWidgets('idiom set · write with AI · phone', (tester) async {
    await pumpIdioms(tester, size: const Size(412, 915), prefs: {'idioms.draft': _draft}, extra: [isPhoneProvider.overrideWithValue(true)]);
    await tester.tap(find.text('Write with AI'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(EchoApp), matchesGoldenFile('mobile/idiom_write_ai_dark.png'));
    await unmountApp(tester);
  });
}
