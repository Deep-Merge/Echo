import 'package:echo/app/app.dart';
import 'package:echo/app/shell/mobile_nav.dart';
import 'package:echo/app/shell/nav_rail.dart';
import 'package:echo/features/studio/coach_panel.dart';
import 'package:echo/features/studio/studio_mobile.dart';
import 'package:echo/features/studio/studio_script.dart';
import 'package:echo/platform/device.dart';
import 'package:flutter/widgets.dart';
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

  testWidgets('phone Studio: full screen, the big button runs the round, the card opens the assessment', (tester) async {
    await pumpStudio(tester, take: fallingMorning, size: _phone, extra: [isPhoneProvider.overrideWithValue(true)]);
    expect(find.byType(MobileStudio), findsOneWidget);
    expect(find.byType(MobileNavBar), findsNothing, reason: 'practice takes the whole screen');

    await tester.tap(find.text('Listen & speak'));
    await settleRound(tester);
    expect(find.text('FIX FIRST'), findsOneWidget);
    expect(find.text("On ‘morning’ the speaker's voice rose. Yours fell."), findsOneWidget);

    await tester.tap(find.text('All details'));
    await tester.pumpAndSettle();
    expect(find.byType(AssessmentPanel), findsOneWidget);
    expect(find.byType(ScoreBreakdown), findsOneWidget);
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
