// Phone & PC, both sides. Update with: flutter test --update-goldens test/goldens
@Tags(['golden'])
library;

import 'package:echo/app/app.dart';
import 'package:echo/app/destinations.dart';
import 'package:echo/link/link_api.dart';
import 'package:echo/link/link_client.dart';
import 'package:echo/link/pc_link.dart';
import 'package:echo/link/phone_link.dart';
import 'package:echo/platform/device.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/golden_support.dart';

/// Running, with a phone paired: no server is started in tests.
class _RunningPcLink extends PcLink {
  @override
  PcLinkState build() => PcLinkState(
    enabled: true,
    running: true,
    code: '482913',
    addresses: const ['192.168.1.20'],
    address: '192.168.1.20',
    phones: [PairedPhone(name: 'Google Pixel 8', tokenHash: 'x', pairedAt: goldenNow.subtract(const Duration(days: 2)), lastSeen: goldenNow)],
    activity: [(DateTime.now(), 'Google Pixel 8', 'checked a take')],
  );
}

/// Paired, online, with lessons in every state.
class _LinkedPhone extends PhoneLink {
  @override
  PhoneLinkState build() => const PhoneLinkState(
    pc: LinkedPc(name: 'DESK-PC', host: '192.168.1.20', port: 47821, token: 't'),
    online: true,
    lessons: [
      RemoteLesson(id: 'a', title: 'Morning stand-up', status: 'ready', revision: 'r1', stage: 'ready'),
      RemoteLesson(id: 'b', title: 'Job interview: tell me about yourself', status: 'ready', revision: 'r2', stage: 'ready'),
      RemoteLesson(id: 'c', title: 'Podcast clip', status: 'ready', revision: 'r3', stage: 'ready'),
      RemoteLesson(id: 'd', title: 'Conference talk.mp4', status: 'preparing', stage: 'transcribing', progress: 0.4),
    ],
    local: {'a': 'r1', 'c': 'r0'},
    downloading: {'b': 0.62},
  );

  @override
  Future<void> refresh() async {}
}

void main() {
  setUpAll(loadGoldenFonts);

  for (final theme in ['dark', 'light']) {
    testWidgets('phone & pc · pc · $theme', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...await appOverrides(TestData(), theme: theme),
            pcLinkProvider.overrideWith(_RunningPcLink.new),
          ],
          child: EchoApp(initialLocation: Destination.link.path),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/link_pc_$theme.png'));
      await unmountApp(tester);
    });

    testWidgets('phone & pc · phone · $theme', (tester) async {
      tester.view.physicalSize = const Size(1000, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...await appOverrides(TestData(), theme: theme),
            isPhoneProvider.overrideWithValue(true),
            phoneLinkProvider.overrideWith(_LinkedPhone.new),
          ],
          child: EchoApp(initialLocation: Destination.link.path),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(find.byType(EchoApp), matchesGoldenFile('screens/link_phone_$theme.png'));
      await unmountApp(tester);
    });
  }
}
