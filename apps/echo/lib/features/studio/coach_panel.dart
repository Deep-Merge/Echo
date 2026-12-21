import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../practice/coach.dart';
import '../../practice/compare.dart';
import 'studio_controller.dart';

const coachPanelWidth = 340.0;

const _dimensionLabels = {
  Dimension.content: 'Words',
  Dimension.melody: 'Melody',
  Dimension.range: 'Pitch range',
  Dimension.emphasis: 'Stress',
  Dimension.rhythm: 'Rhythm',
  Dimension.pauses: 'Pauses',
  Dimension.pace: 'Pace',
  Dimension.evidence: 'Limited evidence',
};

String dimensionLabel(Dimension d) => _dimensionLabels[d]!;

/// One cue at a time, with its three actions and the evidence behind it.
class CoachPanel extends StatelessWidget {
  const CoachPanel({super.key, required this.state, required this.controller, required this.take});

  final StudioState state;
  final StudioController controller;
  final TakeResult? take;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Container(
      width: coachPanelWidth,
      decoration: BoxDecoration(color: p.bgRaised, border: Border(left: BorderSide(color: p.lineSubtle))),
      child: ListView(
        padding: const EdgeInsets.all(Space.x5),
        children: [
          Row(children: [
            Text('COACH', style: echo.text.overline.copyWith(color: p.textTertiary)),
            const Spacer(),
            _status(context),
          ]),
          const SizedBox(height: Space.x4),
          ..._body(context),
        ],
      ),
    );
  }

  Widget _status(BuildContext context) => switch (state.phase) {
        Phase.preview => const Pill('Listening', tone: Tone.reference, dot: true),
        Phase.countdown => Pill('Get ready · ${state.countdown}', tone: Tone.learner, dot: true),
        Phase.capture => const Pill('Recording', tone: Tone.record, dot: true),
        Phase.checking => const Pill('Comparing', tone: Tone.learner, dot: true),
        _ when state.loadingAudio => const Pill('Loading audio', tone: Tone.reference, dot: true),
        _ when take?.comparison.verdict == Verdict.insufficientEvidence => const Pill('Not enough to compare', tone: Tone.caution),
        _ when state.mode == PracticeMode.listen => const Pill('Listening only'),
        _ => const SizedBox.shrink(),
      };

  List<Widget> _body(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final t = take;
    if (state.busy || t == null) {
      final (title, message) = switch (state.phase) {
        Phase.preview => ('Listen', 'Follow the melody under the words. Your turn comes after the gap.'),
        Phase.countdown => ('Get ready', 'Speak when the countdown ends.'),
        Phase.capture => ('Speak now', 'Recording stops by itself when you finish. Press R to stop sooner.'),
        Phase.checking => ('Comparing', 'Listening to your take and lining it up with the original.'),
        _ => switch (state.mode) {
            PracticeMode.listen => ('Listen first', 'Play the sentence, click any word to hear it, or drag across words to loop them.'),
            PracticeMode.echo => ('Echo', 'Listen twice, then imitate. Press Enter to start.'),
            PracticeMode.buildUp => ('Build up', 'Start with the last group and add one group at a time. Press Enter to start.'),
            PracticeMode.blindRecall => ('Blind recall', 'Say the line from memory; words and melody appear after your take. Press Enter to start.'),
          },
      };
      return [
        Text(title, style: echo.text.heading),
        const SizedBox(height: Space.x2),
        Text(message, style: echo.text.bodySecondary),
        if (state.notice != null && !state.busy) ...[
          const SizedBox(height: Space.x4),
          Text(state.notice!, style: echo.text.caption.copyWith(color: p.textSecondary)),
        ],
      ];
    }

    final cue = t.coaching.primary;
    return [
      if (state.notice != null) ...[
        Text(state.notice!, style: echo.text.caption.copyWith(color: p.success)),
        const SizedBox(height: Space.x3),
      ],
      _CueCard(cue: cue, controller: controller, primary: true),
      if (t.content?.approximate ?? false) ...[
        const SizedBox(height: Space.x3),
        _Note(icon: LucideIcons.info, text: "I couldn't check the words in this take, so this comparison is approximate."),
      ],
      for (final w in t.warnings) ...[
        const SizedBox(height: Space.x2),
        _Note(icon: LucideIcons.triangleAlert, text: '$w during this take.'),
      ],
      if (t.coaching.matched.isNotEmpty) ...[
        const SizedBox(height: Space.x5),
        SectionHeader('What matched'),
        for (final m in t.coaching.matched.take(3))
          Padding(
            padding: const EdgeInsets.only(top: Space.x2),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(LucideIcons.check, size: 16, color: p.success),
              const SizedBox(width: Space.x2),
              Expanded(child: Text(m.observation, style: echo.text.bodySecondary)),
            ]),
          ),
      ],
      if (t.coaching.more.isNotEmpty) ...[
        const SizedBox(height: Space.x4),
        _Expandable(
          title: 'More observations (${t.coaching.more.length})',
          child: Column(children: [
            for (final c in t.coaching.more)
              Padding(padding: const EdgeInsets.only(top: Space.x3), child: _CueCard(cue: c, controller: controller, primary: false)),
          ]),
        ),
      ],
      const SizedBox(height: Space.x2),
      _Expandable(title: 'Evidence', child: _Evidence(take: t, cue: cue)),
    ];
  }
}

class _CueCard extends StatelessWidget {
  const _CueCard({required this.cue, required this.controller, required this.primary});
  final Cue cue;
  final StudioController controller;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final tone = cue.positive ? Tone.success : (cue.category == Dimension.evidence ? Tone.caution : Tone.learner);
    final canHearMine = cue.takeStartUs != null || cue.positive;
    return Panel(
      padding: const EdgeInsets.all(Space.x4),
      tone: primary ? p.surface1 : p.bgRaised,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Pill(dimensionLabel(cue.category), tone: tone, dot: true),
        const SizedBox(height: Space.x3),
        Text(cue.observation, style: primary ? echo.text.title : echo.text.body),
        const SizedBox(height: Space.x2),
        Text(cue.exercise, style: echo.text.bodySecondary),
        if (primary) ...[
          const SizedBox(height: Space.x4),
          Wrap(spacing: Space.x2, runSpacing: Space.x2, children: [
            EchoButton(
              label: 'Hear original',
              icon: LucideIcons.volume2,
              size: EchoButtonSize.small,
              onPressed: () => cue.replay == ReplayAction.compare ? controller.hearBoth(cue) : controller.hearOriginal(cue),
            ),
            if (canHearMine)
              EchoButton(
                label: 'Hear mine',
                icon: LucideIcons.mic,
                size: EchoButtonSize.small,
                onPressed: () => controller.hearMine(cue),
              ),
            EchoButton(
              label: cue.replay == ReplayAction.recordPart ? 'Record again' : 'Try again',
              icon: LucideIcons.rotateCcw,
              size: EchoButtonSize.small,
              variant: EchoButtonVariant.learner,
              shortcut: 'Enter',
              onPressed: controller.start,
            ),
          ]),
        ] else
          Padding(
            padding: const EdgeInsets.only(top: Space.x2),
            child: EchoButton(
              label: 'Hear it',
              icon: LucideIcons.volume2,
              size: EchoButtonSize.small,
              variant: EchoButtonVariant.ghost,
              onPressed: () => controller.hearOriginal(cue),
            ),
          ),
      ]),
    );
  }
}

class _Evidence extends StatelessWidget {
  const _Evidence({required this.take, required this.cue});
  final TakeResult take;
  final Cue cue;

  String _s(int us) => (us / 1e6).toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final c = take.comparison;
    final lines = <(String, String)>[
      if (cue.words.isNotEmpty) ('Words', cue.words.join(' ')),
      if (cue.refEndUs > cue.refStartUs) ('Original', '${_s(cue.refStartUs)}–${_s(cue.refEndUs)} s'),
      if (cue.takeStartUs != null) ('Yours', '${_s(cue.takeStartUs!)}–${_s(cue.takeEndUs!)} s'),
      ('Confidence', '${(cue.confidence * 100).round()} %'),
      ('Compared', '${(c.coverage * 100).round()} % of the line'),
      for (final e in c.dimensions.entries)
        if (e.key != Dimension.content) (dimensionLabel(e.key), _metrics(e.key, e.value)),
      if (take.content != null && take.content!.text.isNotEmpty) ('I heard', '“${take.content!.text}”'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (k, v) in lines)
          Padding(
            padding: const EdgeInsets.only(top: Space.x2),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 96, child: Text(k, style: echo.text.caption)),
              Expanded(child: Text(v, style: echo.text.caption.copyWith(color: echo.palette.textSecondary))),
            ]),
          ),
      ],
    );
  }

  String _metrics(Dimension d, DimensionResult r) {
    final m = r.metrics;
    final cov = '${(r.coverage * 100).round()} % covered';
    String n(String k, [int digits = 1]) => (m[k] as num).toDouble().toStringAsFixed(digits);
    return switch (d) {
      Dimension.melody when m['correlation'] != null => 'shape agreement ${n('correlation', 2)}, $cov',
      Dimension.range => 'yours ${n('takeSt')} st, original ${n('refSt')} st',
      Dimension.pace => 'speaking ×${n('speaking', 2)}, articulation ×${n('articulation', 2)}',
      Dimension.pauses => 'yours ${m['takeMs']} ms, original ${m['refMs']} ms in pauses',
      _ => cov,
    };
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 16, color: echo.palette.caution),
      const SizedBox(width: Space.x2),
      Expanded(child: Text(text, style: echo.text.caption.copyWith(color: echo.palette.textSecondary))),
    ]);
  }
}

class _Expandable extends StatefulWidget {
  const _Expandable({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  State<_Expandable> createState() => _ExpandableState();
}

class _ExpandableState extends State<_Expandable> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Pressable(
        onPressed: () => setState(() => _open = !_open),
        semanticLabel: '${widget.title}, ${_open ? 'expanded' : 'collapsed'}',
        builder: (context, s) => Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.x2),
          child: Row(children: [
            Icon(_open ? LucideIcons.chevronDown : LucideIcons.chevronRight, size: 16, color: echo.palette.textSecondary),
            const SizedBox(width: Space.x1),
            Text(widget.title, style: echo.text.label.copyWith(color: s.hovered ? echo.palette.textPrimary : echo.palette.textSecondary)),
          ]),
        ),
      ),
      if (_open) widget.child,
    ]);
  }
}
