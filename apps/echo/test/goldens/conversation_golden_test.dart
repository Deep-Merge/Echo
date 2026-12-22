@Tags(['golden'])
library;

import 'package:echo/app/app.dart';
import 'package:echo/platform/device.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/conversation_test.dart' show conversationDraft, pumpConversation;
import '../features/studio_test.dart' show pumpStudio;
import '../support/golden_support.dart';

void main() {
  setUpAll(loadGoldenFonts);

  for (final theme in ['dark', 'light']) {
    testWidgets('conversation · $theme', (tester) async {
      await pumpConversation(tester, theme: theme, prefs: {'conversation.draft': conversationDraft});
      await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/conversation_$theme.png'));
      await unmountApp(tester);
    });
  }

  testWidgets('conversation · phone', (tester) async {
    await pumpConversation(tester, size: const Size(412, 915), prefs: {'conversation.draft': conversationDraft}, extra: [isPhoneProvider.overrideWithValue(true)]);
    await expectLater(find.byType(EchoApp), matchesGoldenFile('mobile/conversation_dark.png'));
    await unmountApp(tester);
  });

  testWidgets('conversation · write with AI', (tester) async {
    await pumpConversation(tester, prefs: {'conversation.draft': conversationDraft, 'idioms.about': 'Product designer, interviewing for senior roles'});
    await tester.tap(find.text('Write with AI'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/conversation_write_ai_dark.png'));
    await unmountApp(tester);
  });

  testWidgets('studio · conversation', (tester) async {
    await pumpStudio(tester, conversation: true);
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/studio_conversation_dark.png'));
    await unmountApp(tester);
  });

  testWidgets('studio · conversation · phone', (tester) async {
    await pumpStudio(tester, size: const Size(412, 915), conversation: true, extra: [isPhoneProvider.overrideWithValue(true)]);
    await expectLater(find.byType(EchoApp), matchesGoldenFile('mobile/studio_conversation_dark.png'));
    await unmountApp(tester);
  });
}
