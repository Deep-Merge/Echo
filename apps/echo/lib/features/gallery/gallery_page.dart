import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lucide_icons_flutter/lucide_icons_600.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

/// Living catalogue of the design system. Every component appears here in
/// all its variants; golden tests render this page in both themes.
class GalleryPage extends StatelessWidget {
  const GalleryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageScaffold(
      overline: 'Lab',
      title: 'Design gallery',
      subtitle: 'Quiet Studio components, tokens and type.',
      scrollable: true,
      child: GalleryContent(),
    );
  }
}

class GalleryContent extends StatelessWidget {
  const GalleryContent({super.key, this.animate = true});

  /// Disable live animations (golden tests).
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    Widget section(String title, Widget child) => Padding(
      padding: const EdgeInsets.only(bottom: Space.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [SectionHeader(title), child],
      ),
    );
    Widget swatch(String name, Color c) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 96,
          height: 48,
          decoration: BoxDecoration(
            color: c,
            borderRadius: Radii.input,
            border: Border.all(color: p.lineSubtle),
          ),
        ),
        const SizedBox(height: 4),
        Text(name, style: echo.text.caption),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        section(
          'Color',
          Wrap(
            spacing: Space.x3,
            runSpacing: Space.x3,
            children: [
              swatch('bg/base', p.bgBase),
              swatch('bg/raised', p.bgRaised),
              swatch('surface/1', p.surface1),
              swatch('surface/2', p.surface2),
              swatch('surface/3', p.surface3),
              swatch('voice/reference', p.reference),
              swatch('voice/learner', p.learner),
              swatch('state/record', p.record),
              swatch('state/success', p.success),
              swatch('state/caution', p.caution),
              swatch('focus/ring', p.focusRing),
            ],
          ),
        ),
        section(
          'Type',
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hear it. See it. Say it.', style: echo.text.display),
                const SizedBox(height: Space.x2),
                Text(
                  'Display small · Fraunces 28',
                  style: echo.text.displaySmall,
                ),
                const SizedBox(height: Space.x3),
                Text.rich(
                  TextSpan(
                    style: echo.text.transcript,
                    children: [
                      const TextSpan(text: "I've got a quick "),
                      TextSpan(
                        text: 'UP',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: p.reference,
                        ),
                      ),
                      const TextSpan(text: 'date'),
                    ],
                  ),
                ),
                const SizedBox(height: Space.x3),
                Text('Title · Inter 20', style: echo.text.title),
                Text('Heading · Inter 15', style: echo.text.heading),
                Text(
                  'Body · Inter 14 — Keep your voice up through "update."',
                  style: echo.text.body,
                ),
                Text('Secondary body', style: echo.text.bodySecondary),
                Text('Caption · Inter 12', style: echo.text.caption),
                Text('OVERLINE', style: echo.text.overline),
                Text('00:03.420 · 187.4 Hz · +2.6 st', style: echo.text.mono),
              ],
            ),
          ),
        ),
        section(
          'Buttons',
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: Space.x2,
                  runSpacing: Space.x2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    EchoButton(
                      label: 'Hear original',
                      icon: LucideIcons.play,
                      variant: EchoButtonVariant.primary,
                      onPressed: () {},
                    ),
                    EchoButton(
                      label: 'Hear mine',
                      icon: LucideIcons.play,
                      variant: EchoButtonVariant.learner,
                      onPressed: () {},
                    ),
                    EchoButton(
                      label: 'Try again',
                      icon: LucideIcons.rotateCcw,
                      shortcut: 'Enter',
                      onPressed: () {},
                    ),
                    EchoButton(
                      label: 'Ghost',
                      variant: EchoButtonVariant.ghost,
                      onPressed: () {},
                    ),
                    EchoButton(
                      label: 'Stop',
                      icon: LucideIcons600.circleStop,
                      variant: EchoButtonVariant.record,
                      shortcut: 'R',
                      onPressed: () {},
                    ),
                    const EchoButton(label: 'Disabled', onPressed: null),
                  ],
                ),
                const SizedBox(height: Space.x3),
                Wrap(
                  spacing: Space.x2,
                  runSpacing: Space.x2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    EchoButton(
                      label: 'Small',
                      size: EchoButtonSize.small,
                      onPressed: () {},
                    ),
                    EchoButton(label: 'Medium', onPressed: () {}),
                    EchoButton(
                      label: 'Large',
                      size: EchoButtonSize.large,
                      variant: EchoButtonVariant.primary,
                      onPressed: () {},
                    ),
                    EchoIconButton(
                      icon: LucideIcons.repeat,
                      tooltip: 'Repeat',
                      onPressed: () {},
                    ),
                    EchoIconButton(
                      icon: LucideIcons.eyeOff,
                      tooltip: 'Hide hints',
                      selected: true,
                      onPressed: () {},
                    ),
                    EchoIconButton(
                      icon: LucideIcons.star,
                      tooltip: 'Favorite',
                      onPressed: () {},
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        section(
          'Indicators',
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Wrap(
                  spacing: Space.x2,
                  runSpacing: Space.x2,
                  children: [
                    Pill('New'),
                    Pill('Reference', tone: Tone.reference, dot: true),
                    Pill('Mine', tone: Tone.learner, dot: true),
                    Pill(
                      'Recalled',
                      tone: Tone.success,
                      icon: LucideIcons.check,
                    ),
                    Pill('Limited evidence', tone: Tone.caution),
                    Pill('Recording', tone: Tone.record, dot: true),
                  ],
                ),
                const SizedBox(height: Space.x4),
                Row(
                  children: [
                    StatusDot(color: p.record, pulse: animate),
                    Text('Recording', style: echo.text.label),
                    const SizedBox(width: Space.x5),
                    StatusDot(color: p.success),
                    Text('Ready', style: echo.text.label),
                    const SizedBox(width: Space.x5),
                    const Keycap('Space'),
                    const SizedBox(width: 4),
                    const Keycap('R'),
                    const SizedBox(width: 4),
                    const Keycap('Ctrl K'),
                  ],
                ),
                const SizedBox(height: Space.x4),
                SizedBox(
                  width: 320,
                  child: animate
                      ? const _LiveMeter()
                      : const LevelMeter(level: 0.62),
                ),
              ],
            ),
          ),
        ),
        section('Inputs', const _InputsDemo()),
        section(
          'Empty state',
          const Panel(
            child: SizedBox(
              height: 300,
              child: EmptyState(
                icon: LucideIcons.audioWaveform,
                title: 'Open a lesson to practice',
                message:
                    'Each phrase appears with its pitch curve directly under the words.',
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _InputsDemo extends StatefulWidget {
  const _InputsDemo();

  @override
  State<_InputsDemo> createState() => _InputsDemoState();
}

class _InputsDemoState extends State<_InputsDemo> {
  String _view = 'Shape';
  double _speed = 1.0;
  bool _hints = true;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    return Panel(
      child: Wrap(
        spacing: Space.x5,
        runSpacing: Space.x4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SegmentedControl<String>(
            segments: const ['Shape', 'Timing'],
            value: _view,
            onChanged: (v) => setState(() => _view = v),
          ),
          SegmentedControl<double>(
            segments: const [0.75, 0.85, 1.0],
            value: _speed,
            onChanged: (v) => setState(() => _speed = v),
            labelBuilder: (v) => '$v×',
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              EchoSwitch(
                value: _hints,
                onChanged: (v) => setState(() => _hints = v),
                label: 'Show hints',
              ),
              const SizedBox(width: Space.x2),
              Text('Show hints', style: echo.text.label),
            ],
          ),
          const SizedBox(
            width: 280,
            child: EchoTextField(
              hint: 'Search lessons',
              icon: LucideIcons.search,
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveMeter extends StatefulWidget {
  const _LiveMeter();

  @override
  State<_LiveMeter> createState() => _LiveMeterState();
}

class _LiveMeterState extends State<_LiveMeter> {
  late final Timer _t;
  double _level = 0.3;
  final _rng = math.Random(3);

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 90), (_) {
      setState(() => _level = (0.25 + _rng.nextDouble() * 0.55));
    });
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LevelMeter(level: _level);
}
