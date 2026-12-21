import 'package:echo/app/app.dart';
import 'package:echo/app/shell/mobile_nav.dart';
import 'package:echo/app/shell/nav_rail.dart';
import 'package:echo/features/studio/coach_panel.dart';
import 'package:echo/features/studio/studio_mobile.dart';
import 'package:echo/features/studio/studio_script.dart';
import 'package:echo/platform/device.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/golden_support.dart';
import 'studio_test.dart' show fallingMorning, pumpStudio, settleRound;

const _phone = Size(412, 915);

void main() {
  setUpAll(loadGoldenFonts);

  testWidgets('a phone gets tabs at the bottom, not the rail; More holds the rest', (tester) async {
    tester.view.physicalSize = _phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [...await appOverrides(TestData()), isPhoneProvider.overrideWithValue(true)],
      child: const EchoApp(initialLocation: '/today'),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(MobileNavBar), findsOneWidget);
    expect(find.byType(NavRail), findsNothing);
    expect(find.text('Get lessons from your PC'), findsOneWidget, reason: 'a phone makes lessons through the PC');

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Phone & PC'));
    await tester.pumpAndSettle();
    expect(find.text('Connect to your PC'), findsOneWidget);
    await unmountApp(tester);
  });

  testWidgets('phone Studio: the tabs stay, the big button runs the round, the card opens the assessment', (tester) async {
    await pumpStudio(tester, take: fallingMorning, size: _phone, extra: [isPhoneProvider.overrideWithValue(true)]);
    expect(find.byType(MobileStudio), findsOneWidget);
    expect(find.byType(MobileNavBar), findsOneWidget, reason: 'the tabs stay in the Studio');

    await tester.tap(find.text('Listen & speak'));
    await settleRound(tester);
    expect(find.text('FIX FIRST'), findsOneWidget);
    expect(find.text("On ‘morning’ the speaker's voice rose. Yours fell."), findsOneWidget);

    await tester.tap(find.text('All details'));
    await tester.pumpAndSettle();
    expect(find.byType(AssessmentPanel), findsOneWidget);
    expect(find.byType(ScoreBreakdown), findsOneWidget);

    // Android back: closes the sheet, then leaves the lesson for the Library.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AssessmentPanel), findsNothing);
    expect(find.byType(MobileStudio), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MobileStudio), findsNothing);
    expect(find.text('Library'), findsWidgets);
    await unmountApp(tester);
  });

  testWidgets('Android back: other places go to Today; on Today it takes two presses to leave', (tester) async {
    tester.view.physicalSize = _phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final exits = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') exits.add(call.method);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(ProviderScope(
      overrides: [...await appOverrides(TestData()), isPhoneProvider.overrideWithValue(true)],
      child: const EchoApp(initialLocation: '/review'),
    ));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Good evening'), findsOneWidget, reason: 'back to Today');
    expect(exits, isEmpty);

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Press back again to exit'), findsOneWidget);
    expect(exits, isEmpty, reason: 'one press never leaves');

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(exits, ['SystemNavigator.pop'], reason: 'the second press within two seconds leaves');
    await unmountApp(tester);
  });

  testWidgets('phone Studio: swipe the sentence for the next one', (tester) async {
    await pumpStudio(tester, take: fallingMorning, size: _phone, extra: [isPhoneProvider.overrideWithValue(true)]);
    expect(find.text('Sentence 1 of 2', findRichText: true), findsOneWidget);
    await tester.fling(find.byType(StudioScript), const Offset(-300, 0), 1200);
    await tester.pumpAndSettle();
    expect(find.text('Sentence 2 of 2', findRichText: true), findsOneWidget);
    await unmountApp(tester);
  });
}
