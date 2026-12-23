@Tags(['golden'])
library;

import 'package:echo/app/app.dart';
import 'package:echo/platform/device.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/conversation_test.dart' show conversationDraft, pumpConversation;
import '../features/mock_conversation_test.dart' show shallWeStart;
import '../features/studio_test.dart' show pumpStudio, settleRound;
import 'package:echo/features/studio/mock_conversation.dart';
import 'package:echo/features/studio/studio_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

  /// Until the conversation reaches [step].
  Future<void> until(WidgetTester tester, ConversationStep step) async {
    final c = ProviderScope.containerOf(tester.element(find.byType(EchoApp)));
    for (var i = 0; i < 100 && c.read(studioControllerProvider('L1')).conversation?.step != step; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('studio · mock conversation · my turn', (tester) async {
    await pumpStudio(tester, conversation: true, take: shallWeStart);
    await tester.tap(find.text('Mock conversation'));
    await until(tester, ConversationStep.yourTurn);
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/mock_conversation_turn_dark.png'));
    await tester.tap(find.text('Show my lines'));
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/mock_conversation_turn_line_dark.png'));
    await settleRound(tester);
    await unmountApp(tester);
  });

  testWidgets('studio · mock conversation · report', (tester) async {
    await pumpStudio(tester, conversation: true, take: shallWeStart);
    await tester.tap(find.text('Mock conversation'));
    await settleRound(tester);
    await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/mock_conversation_report_dark.png'));
    await unmountApp(tester);
  });

  testWidgets('studio · mock conversation · report · phone', (tester) async {
    await pumpStudio(tester, size: const Size(412, 915), conversation: true, take: shallWeStart, extra: [isPhoneProvider.overrideWithValue(true)]);
    await tester.tap(find.text('Mock conversation'));
    await settleRound(tester);
    await expectLater(find.byType(EchoApp), matchesGoldenFile('mobile/mock_conversation_report_dark.png'));
    await unmountApp(tester);
  });
}
