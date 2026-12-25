import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../practice/score.dart';
import 'coach_panel.dart' show ScoreRing;
import 'mock_conversation.dart';
import 'studio_controller.dart';
import 'studio_data.dart';

/// The Studio during a mock conversation: the conversation as it happens
/// (no script for the learner's lines), then the report.
class MockConversationView extends StatelessWidget {
  const MockConversationView({super.key, required this.lesson, required this.state, required this.controller, required this.level});
  final StudioLesson lesson;
  final StudioState state;
  final StudioController controller;
  final ValueNotifier<double> level;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final c = state.conversation!;
    final compact = context.compact;
    final progress = c.done ? 'Report' : 'Your line ${(c.at + 1).clamp(1, c.lines.length)} of ${c.lines.length}';
    return ColoredBox(
      color: compact ? p.bgRaised : Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(compact ? Space.x1 : Space.x6, compact ? Space.x1 : Space.x5, compact ? Space.x3 : Space.x6, compact ? Space.x2 : Space.x3),
            decoration: compact
                ? BoxDecoration(
                    border: Border(bottom: BorderSide(color: p.lineSubtle)),
                  )
                : null,
            child: Row(
              children: [
                EchoIconButton(
                  icon: c.done ? LucideIcons.arrowLeft : LucideIcons.x,
                  tooltip: c.done ? 'Back to practising lines' : 'End the conversation (Esc)',
                  size: compact ? 40 : 36,
                  onPressed: () => controller.endConversation(),
                ),
                const SizedBox(width: Space.x2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('MOCK CONVERSATION', style: echo.text.overline.copyWith(color: p.textTertiary)),
                      Text(lesson.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: compact ? echo.text.label.copyWith(fontSize: 15) : echo.text.title),
                    ],
                  ),
                ),
                Text(progress, style: echo.text.caption.copyWith(color: p.textSecondary)),
              ],
            ),
          ),
          Expanded(
            child: c.done ? _Report(lesson: lesson, state: state, controller: controller) : _Transcript(lesson: lesson, state: state, controller: controller, level: level),
          ),
        ],
      ),
    );
  }
}

/// Keeps the conversation's newest line in view.
class _Transcript extends StatefulWidget {
  const _Transcript({required this.lesson, required this.state, required this.controller, required this.level});
  final StudioLesson lesson;
  final StudioState state;
  final StudioController controller;
  final ValueNotifier<double> level;

  @override
  State<_Transcript> createState() => _TranscriptState();
}

class _TranscriptState extends State<_Transcript> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(_Transcript old) {
    super.didUpdateWidget(old);
    final a = old.state.conversation, b = widget.state.conversation;
    if (a?.shownUpTo != b?.shownUpTo || a?.step != b?.step || a?.answers.length != b?.answers.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final lesson = widget.lesson;
    final c = widget.state.conversation!;
    final current = c.lines[c.at.clamp(0, c.lines.length - 1)];
    final rows = <Widget>[];
    // One bubble a turn, however many sentences it has.
    for (var i = 0; i <= c.shownUpTo && i < lesson.sentences.length; i = turnSpan(lesson, i).$2 + 1) {
      final s = lesson.sentences[i];
      if (!s.mine) {
        final speaking = widget.state.playing && (c.step == ConversationStep.theySpeak || c.step == ConversationStep.closing) && turnSpan(lesson, i).$2 == c.shownUpTo;
        rows.add(
          _Bubble(
            who: s.turn?.name.isNotEmpty == true ? s.turn!.name : 'They',
            mine: false,
            active: speaking,
            child: Text(turnText(lesson, i), style: echo.text.body),
          ),
        );
        continue;
      }
      final a = c.answers[i];
      final answering = c.step == ConversationStep.yourTurn && i == current && a == null;
      final line = turnText(lesson, i);
      final shown = widget.state.showMyLines;
      final body = answering
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(LucideIcons.mic, size: 16, color: p.record),
                    const SizedBox(width: Space.x2),
                    Expanded(child: Text('Your turn: answer now', style: echo.text.label)),
                  ],
                ),
                if (shown) ...[const SizedBox(height: Space.x2), Text(line, style: echo.text.displaySmall.copyWith(fontSize: 20, height: 1.35))],
                const SizedBox(height: Space.x2),
                ValueListenableBuilder<double>(
                  valueListenable: widget.level,
                  builder: (_, v, _) => LevelMeter(level: v, tone: Tone.record),
                ),
                const SizedBox(height: Space.x3),
                EchoButton(
                  label: "That's my answer",
                  icon: LucideIcons.check,
                  size: EchoButtonSize.small,
                  variant: EchoButtonVariant.secondary,
                  shortcut: 'Enter',
                  onPressed: widget.controller.finishAnswer,
                ),
              ],
            )
          : a == null
          ? Text('…', style: echo.text.bodySecondary)
          : a.missed
          ? Text('No answer heard', style: echo.text.bodySecondary.copyWith(fontStyle: FontStyle.italic))
          : a.checking
          ? Row(
              children: [
                SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: p.textTertiary)),
                const SizedBox(width: Space.x2),
                Text('Answered · checking', style: echo.text.bodySecondary),
              ],
            )
          : Text(a.heardText ?? 'Answered', style: echo.text.body);
      rows.add(
        _Bubble(
          who: 'You',
          mine: true,
          active: answering,
          child: shown && !answering
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    body,
                    const SizedBox(height: Space.x1),
                    Text('Your line: $line', style: echo.text.caption.copyWith(color: p.textTertiary)),
                  ],
                )
              : body,
        ),
      );
    }
    final status = switch (c.step) {
      ConversationStep.theySpeak || ConversationStep.closing => 'Listen…',
      ConversationStep.yourTurn => 'Speak when you are ready. A pause of about a second ends your answer.',
      ConversationStep.checking => 'Checking your answers…',
      ConversationStep.done => '',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(Space.x4, Space.x4, Space.x4, Space.x6),
                children: [
                  if (rows.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: Space.x8),
                      child: Center(child: Text('Starting…', style: echo.text.bodySecondary)),
                    ),
                  ...rows,
                ],
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: Space.x5, vertical: Space.x3),
          decoration: BoxDecoration(
            color: p.bgRaised,
            border: Border(top: BorderSide(color: p.lineSubtle)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(status, style: echo.text.caption.copyWith(color: p.textSecondary)),
              ),
              EchoButton(
                label: widget.state.showMyLines ? 'Hide my lines' : 'Show my lines',
                icon: widget.state.showMyLines ? LucideIcons.eyeOff : LucideIcons.eye,
                size: EchoButtonSize.small,
                variant: widget.state.showMyLines ? EchoButtonVariant.secondary : EchoButtonVariant.ghost,
                shortcut: context.compact ? null : 'H',
                tooltip: widget.state.showMyLines ? 'Answer from memory: hide your lines' : 'Show your line while you answer',
                onPressed: widget.controller.toggleMyLines,
              ),
              const SizedBox(width: Space.x2),
              EchoButton(
                label: 'End',
                icon: LucideIcons.square,
                size: EchoButtonSize.small,
                variant: EchoButtonVariant.ghost,
                shortcut: context.compact ? null : 'Esc',
                onPressed: () => widget.controller.endConversation(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.who, required this.mine, required this.child, this.active = false});
  final String who;
  final bool mine;
  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final accent = mine ? p.learner : p.reference;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x3),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: 0.82,
          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
          child: AnimatedContainer(
            duration: echo.motion(Motion.fast),
            padding: const EdgeInsets.fromLTRB(Space.x4, Space.x3, Space.x4, Space.x3),
            decoration: BoxDecoration(
              color: active ? accent.withValues(alpha: 0.12) : p.surface1,
              borderRadius: Radii.card,
              border: Border.all(color: active ? accent.withValues(alpha: 0.6) : p.lineSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(who, style: echo.text.caption.copyWith(color: accent)),
                const SizedBox(height: Space.x1),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Color _scoreColor(EchoPalette p, int? pct) => switch (pct) {
  null => p.textTertiary,
  >= 80 => p.success,
  >= 60 => p.caution,
  _ => p.learner,
};

class _Report extends StatelessWidget {
  const _Report({required this.lesson, required this.state, required this.controller});
  final StudioLesson lesson;
  final StudioState state;
  final StudioController controller;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: mockConversationPrompt(lesson, state.conversation!)));
    if (context.mounted) {
      EchoToast.show(context, 'Copied. Paste it into ChatGPT, Claude or another AI chat for feedback on your words.', icon: LucideIcons.clipboardCheck);
    }
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final r = ConversationReport.of(lesson, state.conversation!);
    final pct = r.percent;

    Widget metric(String label, String value, String hint) => Expanded(
      child: Panel(
        padding: const EdgeInsets.all(Space.x4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label.toUpperCase(), style: echo.text.overline.copyWith(color: p.textTertiary)),
            const SizedBox(height: Space.x1),
            Text(value, style: echo.text.displaySmall.copyWith(fontSize: 22)),
            Text(hint, style: echo.text.caption.copyWith(color: p.textSecondary)),
          ],
        ),
      ),
    );

    final whole = state.playing && state.source == PlaySource.conversation;
    final preparing = state.notice?.startsWith('Putting the conversation') ?? false;
    final actions = Wrap(
      spacing: Space.x2,
      runSpacing: Space.x2,
      children: [
        EchoButton(
          label: whole ? 'Stop' : (preparing ? 'Preparing…' : 'Play the whole conversation'),
          icon: whole ? LucideIcons.square : LucideIcons.play,
          variant: EchoButtonVariant.learner,
          tooltip: 'Their lines and your answers, one after the other, from start to finish',
          onPressed: preparing ? null : controller.togglePlayConversation,
        ),
        EchoButton(label: 'Again', icon: LucideIcons.rotateCcw, onPressed: controller.startConversation),
        EchoButton(label: 'Copy for AI feedback', icon: LucideIcons.clipboardCopy, onPressed: () => _copy(context)),
        EchoButton(label: 'Back to practice', icon: LucideIcons.arrowLeft, variant: EchoButtonVariant.ghost, onPressed: () => controller.endConversation()),
      ],
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Space.x4, Space.x4, Space.x4, Space.x8),
          children: [
            Panel(
              child: Row(
                children: [
                  ScoreRing(
                    score: TakeScore(overall: r.overall, aspects: const []),
                  ),
                  const SizedBox(width: Space.x5),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('THE WHOLE CONVERSATION', style: echo.text.overline.copyWith(color: p.textTertiary)),
                        const SizedBox(height: Space.x1),
                        Text(r.band, style: echo.text.displaySmall.copyWith(fontSize: 22, height: 1.25, color: _scoreColor(p, pct))),
                        const SizedBox(height: Space.x1),
                        Text(
                          '${r.answered} of ${r.lines.length} lines answered'
                          '${r.ownWords > 0 ? ' · ${r.ownWords} in your own words' : ''}',
                          style: echo.text.caption.copyWith(color: p.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.x3),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  metric('Answer time', r.responseUs == null ? '–' : secondsLabel(r.responseUs!), 'before you start, on average'),
                  const SizedBox(width: Space.x3),
                  metric('Pace', r.pace == null ? '–' : '${(r.pace! * 100).round()}%', 'of the original speed'),
                  const SizedBox(width: Space.x3),
                  metric('Your lines', r.scriptShare == null ? '–' : '${(r.scriptShare! * 100).round()}%', 'of the prepared words'),
                ],
              ),
            ),
            const SizedBox(height: Space.x3),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final a in Aspect.values) _AspectBar(aspect: a, value: r.aspects[a]),
                  if (r.summary.isNotEmpty) ...[
                    const SizedBox(height: Space.x2),
                    for (final line in r.summary)
                      Padding(
                        padding: const EdgeInsets.only(top: Space.x2),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 7),
                              child: Icon(LucideIcons.dot, size: 12, color: p.textTertiary),
                            ),
                            const SizedBox(width: Space.x2),
                            Expanded(child: Text(line, style: echo.text.body)),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: Space.x4),
            actions,
            if (state.notice != null && !preparing) ...[const SizedBox(height: Space.x2), Text(state.notice!, style: echo.text.caption.copyWith(color: p.caution))],
            const SizedBox(height: Space.x6),
            const SectionHeader('Line by line'),
            const SizedBox(height: Space.x3),
            for (final l in r.lines) _LineCard(lesson: lesson, line: l, controller: controller),
          ],
        ),
      ),
    );
  }
}

class _AspectBar extends StatelessWidget {
  const _AspectBar({required this.aspect, required this.value});
  final Aspect aspect;
  final double? value;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final pct = value == null ? null : (value! * 100).round();
    final color = _scoreColor(p, pct);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x3),
      child: Row(
        children: [
          SizedBox(width: 92, child: Text(aspect.label, style: echo.text.label)),
          Expanded(
            child: ClipRRect(
              borderRadius: Radii.pill,
              child: SizedBox(
                height: 6,
                child: LayoutBuilder(
                  builder: (context, c) => Stack(
                    children: [
                      Positioned.fill(child: ColoredBox(color: p.surface3)),
                      if (pct != null)
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: c.maxWidth * pct / 100,
                          child: ColoredBox(color: color),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 48,
            child: Text(
              pct == null ? '–' : '$pct%',
              textAlign: TextAlign.right,
              style: echo.text.mono.copyWith(fontSize: 13, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _LineCard extends StatelessWidget {
  const _LineCard({required this.lesson, required this.line, required this.controller});
  final StudioLesson lesson;
  final LineReport line;
  final StudioController controller;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    String text(int i) => lesson.sentences[i].words.map((w) => w.text).join(' ');
    final cue = lesson.cueOf(line.sentence);
    final question = cue == null ? null : [for (var k = cue.$1; k <= cue.$2; k++) text(k)].join(' ');
    final who = cue == null ? null : lesson.sentences[cue.$2].turn?.name;
    final pct = line.score?.percent;
    final a = line.answer;
    final (badge, tone) = line.missed
        ? ('No answer', Tone.neutral)
        : line.ownWords
        ? ('Own words', Tone.reference)
        : pct == null
        ? ('Not compared', Tone.neutral)
        : ('$pct%', pct >= 80 ? Tone.success : (pct >= 60 ? Tone.caution : Tone.learner));
    final tip = line.tip;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x3),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (question != null) ...[
              Text('${(who == null || who.isEmpty) ? 'They' : who}: $question', style: echo.text.bodySecondary.copyWith(fontStyle: FontStyle.italic)),
              const SizedBox(height: Space.x3),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('YOU SAID', style: echo.text.overline.copyWith(color: p.learner)),
                      const SizedBox(height: 2),
                      Text(line.missed ? '–' : a?.heardText ?? '(not transcribed)', style: echo.text.body),
                      const SizedBox(height: Space.x2),
                      Text('YOUR LINE', style: echo.text.overline.copyWith(color: p.textTertiary)),
                      const SizedBox(height: 2),
                      Text(turnText(lesson, line.sentence), style: echo.text.bodySecondary),
                    ],
                  ),
                ),
                const SizedBox(width: Space.x3),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Pill(badge, tone: tone),
                    if (!line.missed && a?.responseUs != null) ...[
                      const SizedBox(height: Space.x1),
                      Text('answered after ${secondsLabel(a!.responseUs!)}', style: echo.text.caption.copyWith(color: p.textTertiary)),
                    ],
                    if (!line.missed && (a?.withLine ?? false)) ...[const SizedBox(height: Space.x1), Text('with your line on screen', style: echo.text.caption.copyWith(color: p.caution))],
                  ],
                ),
              ],
            ),
            if (tip != null && !line.ownWords) ...[
              const SizedBox(height: Space.x3),
              Text(tip.observation, style: echo.text.label.copyWith(color: tip.positive ? p.success : p.textPrimary)),
              if (!tip.positive) Text(tip.exercise, style: echo.text.caption.copyWith(color: p.textSecondary)),
            ],
            const SizedBox(height: Space.x3),
            Wrap(
              spacing: Space.x2,
              runSpacing: Space.x2,
              children: [
                if (a?.take != null) EchoButton(label: 'Mine', icon: LucideIcons.play, size: EchoButtonSize.small, onPressed: () => controller.hearAnswer(line.sentence)),
                EchoButton(label: 'Original', icon: LucideIcons.play, size: EchoButtonSize.small, onPressed: () => controller.hearAnswer(line.sentence, original: true)),
                EchoButton(
                  label: 'Practise this line',
                  icon: LucideIcons.arrowRight,
                  size: EchoButtonSize.small,
                  variant: EchoButtonVariant.ghost,
                  onPressed: () => controller.endConversation(sentence: line.sentence),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
