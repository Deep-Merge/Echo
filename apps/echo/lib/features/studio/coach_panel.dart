import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../practice/coach.dart';
import '../../practice/compare.dart';
import 'studio_controller.dart';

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

/// Beside the graph on a wide window: what is happening now; after a take,
/// the one thing to work on, then aspect by aspect what matched and what
/// didn't, what went well, the other differences, and the evidence.
class AssessmentPanel extends StatelessWidget {
  const AssessmentPanel({super.key, required this.state, required this.controller, required this.take});

  final StudioState state;
  final StudioController controller;
  final TakeResult? take;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final t = take;
    final coach = CoachPanel(state: state, controller: controller, take: take);
    final children = <Widget>[
      Row(children: [
        Expanded(child: Text('ASSESSMENT', style: echo.text.overline)),
        ?coach._status(),
      ]),
      const SizedBox(height: Space.x4),
    ];
    if (state.busy || t == null) {
      final (title, message) = coach._guideText();
      children.addAll([
        Text(title, style: echo.text.displaySmall.copyWith(fontSize: 24, height: 1.25)),
        const SizedBox(height: Space.x2),
        Text(message, style: echo.text.bodySecondary),
        if (state.notice != null && !state.busy) ...[
          const SizedBox(height: Space.x3),
          Text(state.notice!, style: echo.text.caption.copyWith(color: p.textSecondary)),
        ],
        const SizedBox(height: Space.x6),
        SectionHeader('After your take'),
        const SizedBox(height: Space.x2),
        const Scorecard(take: null),
      ]);
    } else {
      final cue = t.coaching.primary;
      children.addAll([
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
        const SizedBox(height: Space.x6),
        SectionHeader('Aspect by aspect'),
        const SizedBox(height: Space.x2),
        Scorecard(take: t),
        if (t.coaching.matched.isNotEmpty) ...[
          const SizedBox(height: Space.x6),
          SectionHeader('What you did well'),
          for (final m in t.coaching.matched.take(4))
            Padding(
              padding: const EdgeInsets.only(top: Space.x2),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(padding: const EdgeInsets.only(top: 2), child: Icon(LucideIcons.check, size: 16, color: p.success)),
                const SizedBox(width: Space.x2),
                Expanded(child: Text(m.observation, style: echo.text.bodySecondary)),
              ]),
            ),
        ],
        if (t.coaching.more.isNotEmpty) ...[
          const SizedBox(height: Space.x6),
          SectionHeader('Also worth practising (${t.coaching.more.length})'),
          for (final c in t.coaching.more)
            Padding(
              padding: const EdgeInsets.only(top: Space.x3),
              child: _CueCard(cue: c, controller: controller, primary: false),
            ),
        ],
        const SizedBox(height: Space.x4),
        _Expandable(title: 'Evidence', child: _Evidence(take: t, cue: cue)),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }
}

enum _Mark { matched, work, unknown, pending }

/// One line per aspect: matched, to work on, or not enough to judge.
class Scorecard extends StatelessWidget {
  const Scorecard({super.key, required this.take});
  final TakeResult? take;

  static const aspects = [
    Dimension.content,
    Dimension.melody,
    Dimension.emphasis,
    Dimension.range,
    Dimension.rhythm,
    Dimension.pauses,
    Dimension.pace,
  ];

  (_Mark, String?) _mark(Dimension d) {
    final t = take;
    if (t == null) return (_Mark.pending, null);
    final c = t.comparison;
    final issues = [t.coaching.primary, ...t.coaching.more].where((q) => !q.positive && q.category == d);
    final result = c.dimensions[d];
    String? detail;
    if (d == Dimension.content && result != null) {
      final m = result.metrics;
      if (m['matched'] != null && m['expected'] != null) detail = '${m['matched']} of ${m['expected']} words';
    }
    if (issues.isNotEmpty) return (_Mark.work, detail ?? _quote(issues.first.words));
    if (t.coaching.matched.any((q) => q.category == d)) return (_Mark.matched, detail);
    if (result != null && result.coverage >= 0.3) return (_Mark.matched, detail);
    return (_Mark.unknown, detail ?? 'not enough to judge');
  }

  static String? _quote(List<String> words) => words.isEmpty ? null : '‘${words.take(3).join(' ')}${words.length > 3 ? '…' : ''}’';

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Column(children: [
      for (final d in aspects)
        Builder(builder: (context) {
          final (mark, detail) = _mark(d);
          final (icon, color, word) = switch (mark) {
            _Mark.matched => (LucideIcons.circleCheck, p.success, 'Matched'),
            _Mark.work => (LucideIcons.circleAlert, p.learner, 'Work on'),
            _Mark.unknown => (LucideIcons.circleDashed, p.textTertiary, ''),
            _Mark.pending => (LucideIcons.circle, p.lineStrong, ''),
          };
          return Container(
            padding: const EdgeInsets.symmetric(vertical: Space.x2),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.lineSubtle))),
            child: Row(children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: Space.x3),
              Text(dimensionLabel(d),
                  style: echo.text.body.copyWith(color: mark == _Mark.pending ? p.textSecondary : p.textPrimary)),
              const SizedBox(width: Space.x3),
              if (word.isNotEmpty || detail != null)
                Expanded(
                  child: Text(
                    [if (word.isNotEmpty) word, ?detail].join(' · '),
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    style: echo.text.caption.copyWith(color: mark == _Mark.work ? p.learner : p.textSecondary),
                  ),
                ),
            ]),
          );
        }),
    ]);
  }
}

/// Under the graph: what is happening now, or after a take the one thing
/// to work on, with its three actions; the rest folds into Details.
class CoachPanel extends StatelessWidget {
  const CoachPanel({super.key, required this.state, required this.controller, required this.take});

  final StudioState state;
  final StudioController controller;
  final TakeResult? take;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final t = take;
    if (state.busy || t == null) return _guide(context);
    final cue = t.coaching.primary;
    return Panel(
      padding: const EdgeInsets.fromLTRB(Space.x5, Space.x4, Space.x4, Space.x4),
      tone: p.surface1,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
        const SizedBox(height: Space.x2),
        _Expandable(
          title: 'Details',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (t.coaching.matched.isNotEmpty) ...[
              const SizedBox(height: Space.x2),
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
              SectionHeader('More observations (${t.coaching.more.length})'),
              Wrap(spacing: Space.x3, runSpacing: Space.x3, children: [
                for (final c in t.coaching.more)
                  SizedBox(width: 340, child: _CueCard(cue: c, controller: controller, primary: false)),
              ]),
            ],
            const SizedBox(height: Space.x4),
            SectionHeader('Evidence'),
            _Evidence(take: t, cue: cue),
          ]),
        ),
      ]),
    );
  }

  (String, String) _guideText() => switch (state.phase) {
      Phase.preview => ('Listen', 'Follow the melody. Your turn comes after the gap.'),
      Phase.countdown => ('Get ready', 'Speak when the countdown ends.'),
      Phase.capture => ('Speak now', 'Recording stops by itself when you finish. Press R to stop sooner.'),
      Phase.checking => ('Comparing', 'Listening to your take and lining it up with the original.'),
      _ => switch (state.mode) {
          PracticeMode.listen => ('Listen first', 'Play the sentence, click any word to hear it, or drag across words to loop them.'),
          PracticeMode.echo => ('Echo', 'Listen, then imitate. Press Enter to start.'),
          PracticeMode.buildUp => ('Build up', 'Start with the last group and add one group at a time. Press Enter to start.'),
          PracticeMode.blindRecall => ('Blind recall', 'Say the line from memory; words and melody appear after your take. Press Enter to start.'),
        },
      };

  /// No take yet, or a round in progress: one calm line.
  Widget _guide(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final (title, message) = _guideText();
    final status = _status();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.x1),
      child: Wrap(
        spacing: Space.x3,
        runSpacing: Space.x2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ?status,
          Text(title, style: echo.text.heading),
          Text(message, style: echo.text.bodySecondary),
          if (state.notice != null && !state.busy) Text(state.notice!, style: echo.text.caption.copyWith(color: p.textSecondary)),
        ],
      ),
    );
  }

  Widget? _status() => switch (state.phase) {
        Phase.preview => const Pill('Listening', tone: Tone.reference, dot: true),
        Phase.countdown => Pill('Get ready · ${state.countdown}', tone: Tone.learner, dot: true),
        Phase.capture => const Pill('Recording', tone: Tone.record, dot: true),
        Phase.checking => const Pill('Comparing', tone: Tone.learner, dot: true),
        _ when state.loadingAudio => const Pill('Loading audio', tone: Tone.reference, dot: true),
        _ when take?.comparison.verdict == Verdict.insufficientEvidence => const Pill('Not enough to compare', tone: Tone.caution),
        _ => null,
      };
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
    if (primary) {
      return Wrap(
        spacing: Space.x5,
        runSpacing: Space.x3,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Pill(dimensionLabel(cue.category), tone: tone, dot: true),
              const SizedBox(height: Space.x2),
              Text(cue.observation, style: echo.text.displaySmall.copyWith(fontSize: 22, height: 1.3)),
              const SizedBox(height: Space.x1),
              Text(cue.exercise, style: echo.text.bodySecondary),
            ]),
          ),
          _Listen(cue: cue, controller: controller, canHearMine: canHearMine),
        ],
      );
    }
    return Panel(
      padding: const EdgeInsets.all(Space.x4),
      tone: p.bgRaised,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Pill(dimensionLabel(cue.category), tone: tone, dot: true),
        const SizedBox(height: Space.x3),
        Text(cue.observation, style: echo.text.body),
        const SizedBox(height: Space.x2),
        Text(cue.exercise, style: echo.text.bodySecondary),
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

/// Two rows of listening: the spot the cue is about, then the whole line,
/// each as the original and as yours; then Try again.
class _Listen extends StatelessWidget {
  const _Listen({required this.cue, required this.controller, required this.canHearMine});
  final Cue cue;
  final StudioController controller;
  final bool canHearMine;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final spot = cue.words.isEmpty || cue.refEndUs <= cue.refStartUs
        ? null
        : cue.words.length <= 3
            ? cue.words.join(' ')
            : '${cue.words.first} … ${cue.words.last}';
    Widget row(String label, List<Widget> buttons) => Wrap(
          spacing: Space.x2,
          runSpacing: Space.x2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(width: context.scaled(92), child: Text(label, style: echo.text.caption, overflow: TextOverflow.ellipsis)),
            ...buttons,
          ],
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      if (spot != null) ...[
        row('Just ‘$spot’', [
          EchoButton(
            label: 'Original',
            icon: LucideIcons.volume2,
            size: EchoButtonSize.small,
            tooltip: 'Hear ‘$spot’ from the original',
            onPressed: () => controller.hearOriginal(cue),
          ),
          if (canHearMine)
            EchoButton(
              label: 'Mine',
              icon: LucideIcons.mic,
              size: EchoButtonSize.small,
              tooltip: 'Hear ‘$spot’ from your take',
              onPressed: () => controller.hearMine(cue),
            ),
          if (cue.replay == ReplayAction.compare && canHearMine)
            EchoButton(
              label: 'Both',
              icon: LucideIcons.arrowLeftRight,
              size: EchoButtonSize.small,
              tooltip: 'Original, then yours',
              onPressed: () => controller.hearBoth(cue),
            ),
        ]),
        const SizedBox(height: Space.x2),
      ],
      row('Whole line', [
        EchoButton(
          label: 'Original',
          icon: LucideIcons.volume2,
          size: EchoButtonSize.small,
          tooltip: 'Hear the whole line from the original',
          onPressed: () => controller.hearWhole(mine: false),
        ),
        EchoButton(
          label: 'Mine',
          icon: LucideIcons.mic,
          size: EchoButtonSize.small,
          tooltip: 'Hear your whole take',
          onPressed: () => controller.hearWhole(mine: true),
        ),
      ]),
      const SizedBox(height: Space.x3),
      EchoButton(
        label: cue.replay == ReplayAction.recordPart ? 'Record again' : 'Try again',
        icon: LucideIcons.rotateCcw,
        variant: EchoButtonVariant.learner,
        shortcut: 'Enter',
        onPressed: controller.start,
      ),
    ]);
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
