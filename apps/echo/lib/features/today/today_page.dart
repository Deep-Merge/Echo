import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/clock.dart';
import '../../app/destinations.dart';
import '../../platform/device.dart';
import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

/// Today — first-use state. The plan structure is shown from day one so the
/// routine is clear; steps activate once lessons exist (D6).
class TodayPage extends ConsumerWidget {
  const TodayPage({super.key});

  static String _greeting(DateTime now) => switch (now.hour) {
    < 5 => 'Good evening',
    < 12 => 'Good morning',
    < 18 => 'Good afternoon',
    _ => 'Good evening',
  };

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    return PageScaffold(
      overline:
          '${_weekdays[now.weekday - 1]}, ${_months[now.month - 1]} ${now.day}',
      title: _greeting(now),
      subtitle:
          'Fifteen focused minutes a day: listen, imitate, then speak on your own.',
      scrollable: true,
      child: LayoutBuilder(
        builder: (context, c) {
          // Side-by-side only when the text still fits; large text sizes stack.
          final wide = c.maxWidth > 900 * MediaQuery.textScalerOf(context).scale(1);
          final hero = const _StartHero();
          final plan = const _PlanCard();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 3, child: hero),
                      const SizedBox(width: Space.x4),
                      Expanded(flex: 2, child: plan),
                    ],
                  ),
                )
              else ...[
                hero,
                const SizedBox(height: Space.x4),
                plan,
              ],
              const SizedBox(height: Space.x4),
              const _InsightRow(),
            ],
          );
        },
      ),
    );
  }
}

class _StartHero extends StatelessWidget {
  const _StartHero();

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: Radii.card,
        border: Border.all(color: p.lineSubtle),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            p.surface1,
            Color.lerp(p.surface1, p.reference, p.isDark ? 0.10 : 0.06)!,
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -30,
            width: 360,
            height: 300,
            child: DotGrid(
              color: p.reference.withValues(alpha: 0.28),
              spacing: 14,
              radius: 1.3,
              fade: DotGridFade.radial,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(Space.x6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Pill('First step', tone: Tone.reference, dot: true),
                const SizedBox(height: Space.x4),
                Text('Hear it. See it. Say it.', style: echo.text.display),
                const SizedBox(height: Space.x3),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Text(
                    'Bring in a clip or a script. Echo places every word over its melody, '
                    'so you can hear exactly where the voice rises, falls and pauses.',
                    style: echo.text.bodySecondary,
                  ),
                ),
                const SizedBox(height: Space.x5),
                Consumer(
                  builder: (context, ref, _) => ref.watch(isPhoneProvider)
                      // A phone makes lessons through Echo on the PC.
                      ? EchoButton(
                          label: 'Get lessons from your PC',
                          icon: LucideIcons.monitorSmartphone,
                          variant: EchoButtonVariant.primary,
                          size: EchoButtonSize.large,
                          onPressed: () => context.go(Destination.link.path),
                        )
                      : Wrap(
                          spacing: Space.x2,
                          runSpacing: Space.x2,
                          children: [
                            EchoButton(
                              label: 'Create a lesson',
                              icon: LucideIcons.plus,
                              variant: EchoButtonVariant.primary,
                              size: EchoButtonSize.large,
                              onPressed: () => context.go(Destination.library.path),
                            ),
                            EchoButton(
                              label: 'Open the audio lab',
                              icon: LucideIcons.flaskConical,
                              variant: EchoButtonVariant.ghost,
                              size: EchoButtonSize.large,
                              onPressed: () => context.go(Destination.diagnostics.path),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard();

  static const _steps = [
    (LucideIcons.history, 'Recall yesterday', 2),
    (LucideIcons.waves, 'Hear the melody', 3),
    (LucideIcons.mic, 'Imitate three groups', 4),
    (LucideIcons.eyeOff, 'Speak without hints', 3),
    (LucideIcons.messageSquareText, 'Give a fresh answer', 2),
    (LucideIcons.scale, 'Compare first and best', 1),
  ];

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            "Today's plan",
            trailing: Text('15 min', style: echo.text.mono),
          ),
          for (final (i, (icon, label, minutes)) in _steps.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  // Timeline dots connect the steps.
                  SizedBox(
                    width: 20,
                    child: Column(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: i == 0 ? p.reference : p.lineStrong,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.x2),
                  Icon(icon, size: 16, color: p.textTertiary),
                  const SizedBox(width: Space.x2),
                  Expanded(
                    child: Text(
                      label,
                      style: echo.text.label.copyWith(color: p.textSecondary),
                    ),
                  ),
                  Text(
                    '$minutes min',
                    style: echo.text.mono.copyWith(color: p.textTertiary),
                  ),
                ],
              ),
            ),
          const SizedBox(height: Space.x3),
          Text(
            'Your plan fills in after your first lesson.',
            style: echo.text.caption.copyWith(color: p.textTertiary),
          ),
          const SizedBox(height: Space.x3),
          const EchoButton(
            label: 'Start hands-free',
            icon: LucideIcons.play,
            expand: true,
            onPressed: null,
            tooltip: 'Available once you have a lesson',
          ),
        ],
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow();

  @override
  Widget build(BuildContext context) {
    Widget tile(IconData icon, String title, String body) {
      final echo = context.echo;
      final p = echo.palette;
      return Panel(
        padding: const EdgeInsets.all(Space.x4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: p.surface2,
                borderRadius: Radii.input,
              ),
              child: Icon(icon, size: 17, color: p.textSecondary),
            ),
            const SizedBox(width: Space.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: echo.text.label),
                  const SizedBox(height: 2),
                  Text(body, style: echo.text.caption),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        final tiles = [
          tile(
            LucideIcons.refreshCw,
            'Nothing due for review',
            'Difficult moments you save will return here on schedule.',
          ),
          tile(
            LucideIcons.target,
            'No focus yet',
            'Echo suggests a focus only after it sees the same pattern in several sessions.',
          ),
          tile(
            LucideIcons.headphones,
            'Headphones recommended',
            'They keep the reference out of your recording.',
          ),
        ];
        if (c.maxWidth < 900 * MediaQuery.textScalerOf(context).scale(1)) {
          return Column(
            children: [
              for (final t in tiles)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.x3),
                  child: t,
                ),
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, t) in tiles.indexed) ...[
                if (i > 0) const SizedBox(width: Space.x4),
                Expanded(child: t),
              ],
            ],
          ),
        );
      },
    );
  }
}
