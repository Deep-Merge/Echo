// The Studio on a phone held upright: one sentence at a time, the melody
// full width, one big button for the round (listen, then speak), the
// original and your take on either side of it, and the result as a card that
// opens the whole assessment in a sheet. Swipe the sentence to move on.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/destinations.dart';
import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../practice/score.dart';
import 'coach_panel.dart';
import 'melody_graph.dart';
import 'sentences_column.dart';
import 'studio_controller.dart';
import 'studio_data.dart';
import 'studio_script.dart';
import 'transport_bar.dart' show TimingButton;

class MobileStudio extends ConsumerWidget {
  const MobileStudio({
    super.key,
    required this.lesson,
    required this.playhead,
    required this.level,
    required this.status,
    required this.favorite,
    required this.onFavorite,
    required this.flagged,
  });

  final StudioLesson lesson;
  final ValueNotifier<int?> playhead;
  final ValueNotifier<double> level;
  final Map<String, UnitStatus> status;
  final bool favorite;
  final VoidCallback onFavorite;
  final Set<int> flagged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final echo = context.echo;
    final p = echo.palette;
    final st = ref.watch(studioControllerProvider(lesson.lessonId));
    final ctl = ref.read(studioControllerProvider(lesson.lessonId).notifier);
    final take = ctl.latestTake;
    final unit = ctl.unit;

    void swipe(DragEndDetails d) {
      final v = d.primaryVelocity ?? 0;
      if (st.busy || v.abs() < 250) return;
      ctl.stepSentence(v < 0 ? 1 : -1);
    }

    return ColoredBox(
      color: p.bgRaised,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _TopBar(lesson: lesson, state: st, controller: ctl, status: status, favorite: favorite, onFavorite: onFavorite),
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.x4, Space.x2, Space.x4, 0),
          child: _ModeTabs(state: st, controller: ctl),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Space.x4, Space.x4, Space.x4, Space.x4),
            children: [
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragEnd: swipe,
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(MediaQuery.textScalerOf(context).scale(16) / 16 * 0.78 * st.graphZoom),
                  ),
                  child: StudioScript(lesson: lesson, state: st, controller: ctl, unit: unit, playhead: playhead, flagged: flagged),
                ),
              ),
              if (st.hints.isNotEmpty && !st.concealed) ...[
                const SizedBox(height: Space.x2),
                ScriptLegend(hints: st.hints),
              ],
              if (st.mode == PracticeMode.buildUp) ...[
                const SizedBox(height: Space.x2),
                Text(
                  'Step ${st.buildStep + 1} of ${ctl.buildSteps().length}: ${ctl.wordsOf(unit).map((w) => w.text).join(' ')}',
                  style: echo.text.bodySecondary,
                ),
              ],
              const SizedBox(height: Space.x4),
              Container(
                decoration: BoxDecoration(color: p.surface1, borderRadius: Radii.card, border: Border.all(color: p.lineSubtle)),
                padding: const EdgeInsets.fromLTRB(Space.x3, Space.x3, Space.x3, Space.x2),
                child: Stack(children: [
                  MelodyGraph(
                    lesson: lesson,
                    state: st,
                    controller: ctl,
                    unit: unit,
                    take: take,
                    playhead: playhead,
                    header: MelodyLegend(showTake: take != null && !st.concealed),
                  ),
                  if (st.phase == Phase.countdown)
                    Positioned.fill(
                      child: ColoredBox(
                        color: p.surface1.withValues(alpha: 0.85),
                        child: Center(child: Text('${st.countdown}', style: echo.text.display.copyWith(color: p.learner, fontSize: 64))),
                      ),
                    ),
                ]),
              ),
              const SizedBox(height: Space.x3),
              if (st.busy || take == null)
                _Status(state: st, controller: ctl, take: take)
              else
                _ResultCard(lessonId: lesson.lessonId),
              if (st.loop != null) ...[
                const SizedBox(height: Space.x3),
                Align(
                  alignment: Alignment.centerLeft,
                  child: EchoButton(
                    label: 'Clear loop',
                    icon: LucideIcons.x,
                    size: EchoButtonSize.small,
                    variant: EchoButtonVariant.ghost,
                    onPressed: () => ctl.setLoop(null),
                  ),
                ),
              ],
              const SizedBox(height: Space.x3),
              Text('Tap a word to hear it · drag across the graph to loop words · swipe the sentence for the next one',
                  style: echo.text.caption.copyWith(color: p.textTertiary)),
            ],
          ),
        ),
        _Transport(state: st, controller: ctl, hasTake: take != null, level: level),
      ]),
    );
  }
}

// ----------------------------------------------------------------- top ---

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.lesson,
    required this.state,
    required this.controller,
    required this.status,
    required this.favorite,
    required this.onFavorite,
  });
  final StudioLesson lesson;
  final StudioState state;
  final StudioController controller;
  final Map<String, UnitStatus> status;
  final bool favorite;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final st = state;
    final n = lesson.sentences.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.x1, Space.x1, Space.x1, 0),
      child: Row(children: [
        EchoIconButton(icon: LucideIcons.arrowLeft, tooltip: 'Back to Library', size: 44, iconSize: 20, onPressed: () => context.go(Destination.library.path)),
        Expanded(
          child: Column(children: [
            Text(lesson.title.toUpperCase(),
                maxLines: 1, overflow: TextOverflow.ellipsis, style: echo.text.overline.copyWith(color: p.textTertiary)),
            const SizedBox(height: 2),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              EchoIconButton(
                icon: LucideIcons.chevronLeft,
                tooltip: 'Previous sentence',
                size: 32,
                onPressed: st.busy || st.sentence == 0 ? null : () => controller.stepSentence(-1),
              ),
              Pressable(
                onPressed: () => _sentences(context),
                semanticLabel: 'Sentence ${st.sentence + 1} of $n. Show all sentences',
                builder: (context, s) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.x2, vertical: Space.x1),
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: 'Sentence ${st.sentence + 1}', style: echo.text.label.copyWith(fontSize: 15)),
                    TextSpan(text: ' of $n', style: echo.text.label.copyWith(fontSize: 15, color: p.textTertiary)),
                  ])),
                ),
              ),
              EchoIconButton(
                icon: LucideIcons.chevronRight,
                tooltip: 'Next sentence',
                size: 32,
                onPressed: st.busy || st.sentence >= n - 1 ? null : () => controller.stepSentence(1),
              ),
            ]),
          ]),
        ),
        EchoIconButton(
          icon: LucideIcons.slidersHorizontal,
          tooltip: 'Practice settings',
          size: 44,
          iconSize: 20,
          onPressed: () => showEchoSheet<void>(
            context,
            title: 'Practice settings',
            builder: (_) => _Settings(lessonId: lesson.lessonId, favorite: favorite, onFavorite: onFavorite),
          ),
        ),
      ]),
    );
  }

  void _sentences(BuildContext context) => showEchoSheet<void>(
        context,
        expand: true,
        scrollable: false,
        builder: (sheet) => Consumer(
          builder: (context, ref, _) => SentencesColumn(
            lesson: lesson,
            state: ref.watch(studioControllerProvider(lesson.lessonId)),
            controller: controller,
            status: status,
            width: null,
            onSelected: () => Navigator.of(sheet).pop(),
          ),
        ),
      );
}

String _short(PracticeMode m) => switch (m) {
      PracticeMode.listen => 'Listen',
      PracticeMode.echo => 'Echo',
      PracticeMode.buildUp => 'Build',
      PracticeMode.blindRecall => 'Recall',
    };

/// The four practice modes as equal tabs across the screen.
class _ModeTabs extends StatelessWidget {
  const _ModeTabs({required this.state, required this.controller});
  final StudioState state;
  final StudioController controller;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: p.surface2, borderRadius: Radii.pill),
      child: Row(children: [
        for (final m in PracticeMode.values)
          Expanded(
            child: Pressable(
              onPressed: state.busy ? null : () => controller.setMode(m),
              semanticLabel: m.label,
              isToggled: m == state.mode,
              builder: (context, s) => AnimatedContainer(
                duration: echo.motion(Motion.fast),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: m == state.mode ? p.surface1 : null,
                  borderRadius: Radii.pill,
                  boxShadow: m == state.mode ? [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 6, offset: const Offset(0, 1))] : null,
                ),
                child: Text(
                  _short(m),
                  style: echo.text.label.copyWith(
                    fontSize: 13,
                    color: m == state.mode ? p.textPrimary : p.textSecondary,
                    fontWeight: m == state.mode ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

// -------------------------------------------------------------- middle ---

/// Before a take, and while one runs: what happens now.
class _Status extends StatelessWidget {
  const _Status({required this.state, required this.controller, required this.take});
  final StudioState state;
  final StudioController controller;
  final TakeResult? take;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final (title, message, tone) = switch (state.phase) {
      Phase.preview => ('Listen', 'Follow the melody. Your turn comes after the gap.', p.reference),
      Phase.countdown => ('Get ready', 'Speak when the countdown ends.', p.learner),
      Phase.capture => ('Speak now', 'Recording stops by itself when you finish.', p.record),
      Phase.checking => ('Comparing', 'Lining your take up with the original.', p.learner),
      _ => switch (state.mode) {
          PracticeMode.listen => ('Listen first', 'Tap play and follow the line: where it rises, falls and pauses.', p.reference),
          PracticeMode.echo => ('Your turn', 'Tap the big button: hear the line, then say it the same way.', p.learner),
          PracticeMode.buildUp => ('Build it up', 'Start with the last words, then add more each time.', p.learner),
          PracticeMode.blindRecall => ('From memory', 'Say the line without looking. The words show after your take.', p.learner),
        },
    };
    return Container(
      padding: const EdgeInsets.all(Space.x4),
      decoration: BoxDecoration(color: p.surface1, borderRadius: Radii.card, border: Border.all(color: p.lineSubtle)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          margin: const EdgeInsets.only(top: 6),
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
        ),
        const SizedBox(width: Space.x3),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: echo.text.heading),
            const SizedBox(height: 2),
            Text(message, style: echo.text.bodySecondary),
            if (state.notice != null && !state.busy) ...[
              const SizedBox(height: Space.x2),
              Text(state.notice!, style: echo.text.caption.copyWith(color: p.caution)),
            ],
          ]),
        ),
      ]),
    );
  }
}

/// After a take: the match, the one thing to fix; tap for everything.
class _ResultCard extends ConsumerWidget {
  const _ResultCard({required this.lessonId});
  final String lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final echo = context.echo;
    final p = echo.palette;
    final st = ref.watch(studioControllerProvider(lessonId));
    final ctl = ref.read(studioControllerProvider(lessonId).notifier);
    final take = ctl.latestTake!;
    final score = scoreTake(take.comparison, take.coaching, content: take.content);
    final cue = take.coaching.primary;
    return Pressable(
      onPressed: () => _open(context),
      semanticLabel: 'Assessment: ${score.band}. Open the details',
      builder: (context, s) => Container(
        padding: const EdgeInsets.all(Space.x4),
        decoration: BoxDecoration(
          color: s.pressed ? p.surface2 : p.surface1,
          borderRadius: Radii.card,
          border: Border.all(color: p.lineSubtle),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (st.notice != null) ...[
            Text(st.notice!, style: echo.text.caption.copyWith(color: p.success)),
            const SizedBox(height: Space.x2),
          ],
          Row(children: [
            ScoreRing(score: score, size: 64),
            const SizedBox(width: Space.x4),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(score.band, style: echo.text.heading),
                const SizedBox(height: Space.x1),
                Wrap(spacing: Space.x2, runSpacing: 4, children: [
                  for (final a in score.aspects)
                    if (a.percent != null) _AspectChip(label: a.aspect.label, percent: a.percent!, issue: a.issues.isNotEmpty),
                ]),
              ]),
            ),
          ]),
          const SizedBox(height: Space.x3),
          Divider(height: 1, color: p.lineSubtle),
          const SizedBox(height: Space.x3),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(cue.positive ? LucideIcons.circleCheck : LucideIcons.circleAlert, size: 18, color: cue.positive ? p.success : p.learner),
            const SizedBox(width: Space.x2),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(cue.positive ? 'NEXT STEP' : 'FIX FIRST', style: echo.text.overline.copyWith(color: p.textTertiary, fontSize: 10)),
                Text(cue.observation, style: echo.text.body, maxLines: 3, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ]),
          const SizedBox(height: Space.x3),
          Row(children: [
            if (cue.refEndUs > cue.refStartUs) ...[
              EchoButton(label: 'Hear it', icon: LucideIcons.volume2, size: EchoButtonSize.small, onPressed: () => ctl.hearOriginal(cue)),
              const SizedBox(width: Space.x2),
            ],
            const Spacer(),
            Text('All details', style: echo.text.label.copyWith(color: p.reference)),
            Icon(LucideIcons.chevronUp, size: 18, color: p.reference),
          ]),
        ]),
      ),
    );
  }

  void _open(BuildContext context) => showEchoSheet<void>(
        context,
        expand: true,
        builder: (sheet) => Consumer(builder: (context, ref, _) {
          final st = ref.watch(studioControllerProvider(lessonId));
          final ctl = ref.read(studioControllerProvider(lessonId).notifier);
          // A new round started from the sheet (Try again): back to the Studio.
          if (st.busy) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (Navigator.of(sheet).canPop()) Navigator.of(sheet).pop();
            });
          }
          return AssessmentPanel(state: st, controller: ctl, take: ctl.latestTake);
        }),
      );
}

class _AspectChip extends StatelessWidget {
  const _AspectChip({required this.label, required this.percent, required this.issue});
  final String label;
  final int percent;
  final bool issue;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final color = percent >= 80 && !issue ? p.success : (percent >= 60 ? p.caution : p.learner);
    return Text.rich(TextSpan(children: [
      TextSpan(text: '$label ', style: echo.text.caption.copyWith(color: p.textSecondary)),
      TextSpan(text: '$percent%', style: echo.text.caption.copyWith(color: color, fontWeight: FontWeight.w600)),
    ]));
  }
}

// -------------------------------------------------------------- bottom ---

class _Transport extends StatelessWidget {
  const _Transport({required this.state, required this.controller, required this.hasTake, required this.level});
  final StudioState state;
  final StudioController controller;
  final bool hasTake;
  final ValueNotifier<double> level;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final st = state;
    bool playing(PlaySource s) => st.playing && st.source == s;
    return Container(
      decoration: BoxDecoration(color: p.bgBase, border: Border(top: BorderSide(color: p.lineSubtle))),
      padding: const EdgeInsets.fromLTRB(Space.x4, Space.x3, Space.x4, Space.x3),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, crossAxisAlignment: CrossAxisAlignment.start, children: [
        _SideButton(
          label: playing(PlaySource.original) ? 'Stop' : 'Original',
          icon: playing(PlaySource.original) ? LucideIcons.square : LucideIcons.play,
          color: p.reference,
          soft: p.referenceSoft,
          onPressed: st.busy && !playing(PlaySource.original) ? null : () => controller.togglePlay(),
        ),
        _BigButton(state: st, controller: controller, level: level),
        _SideButton(
          label: playing(PlaySource.mine) ? 'Stop' : 'Mine',
          icon: playing(PlaySource.mine) ? LucideIcons.square : LucideIcons.play,
          color: p.learner,
          soft: p.learnerSoft,
          onPressed: !hasTake || st.busy && !playing(PlaySource.mine) ? null : () => controller.togglePlay(PlaySource.mine),
        ),
      ]),
    );
  }
}

class _SideButton extends StatelessWidget {
  const _SideButton({required this.label, required this.icon, required this.color, required this.soft, required this.onPressed});
  final String label;
  final IconData icon;
  final Color color;
  final Color soft;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final on = onPressed != null;
    return Pressable(
      onPressed: onPressed,
      semanticLabel: label,
      pressScale: 0.92,
      builder: (context, s) => SizedBox(
        width: 84,
        child: Column(children: [
          const SizedBox(height: 10),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: on ? soft : p.surface2, shape: BoxShape.circle),
            child: Icon(icon, size: 22, color: on ? color : p.textTertiary),
          ),
          const SizedBox(height: 6),
          Text(label, style: echo.text.caption.copyWith(color: on ? p.textPrimary : p.textTertiary, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

/// The round: in Echo, hear the line then say it; Stop while it runs.
class _BigButton extends StatelessWidget {
  const _BigButton({required this.state, required this.controller, required this.level});
  final StudioState state;
  final StudioController controller;
  final ValueNotifier<double> level;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final st = state;
    final (label, icon, color, VoidCallback? onTap) = switch (st.phase) {
      Phase.capture => ('Stop', LucideIcons.square, p.record, controller.stopRecording),
      Phase.preview => ('Listening…', LucideIcons.x, p.reference, controller.cancel),
      Phase.countdown => ('Get ready', LucideIcons.x, p.learner, controller.cancel),
      Phase.checking => ('Comparing…', LucideIcons.loader, p.learner, null),
      _ => switch (st.mode) {
          PracticeMode.listen => ('Listen', LucideIcons.headphones, p.reference, controller.start),
          PracticeMode.blindRecall => ('Speak', LucideIcons.mic, p.record, controller.start),
          _ => ('Listen & speak', LucideIcons.mic, p.record, controller.start),
        },
    };
    return Pressable(
      onPressed: onTap,
      semanticLabel: label,
      pressScale: 0.94,
      builder: (context, s) => Column(mainAxisSize: MainAxisSize.min, children: [
        ValueListenableBuilder<double>(
          valueListenable: level,
          builder: (context, v, child) {
            final glow = st.phase == Phase.capture ? 4 + 14 * math.sqrt(v.clamp(0.0, 1.0)) : 0.0;
            return Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 6)),
                  if (glow > 0) BoxShadow(color: color.withValues(alpha: 0.35), spreadRadius: glow),
                ],
              ),
              child: child,
            );
          },
          child: st.phase == Phase.countdown
              ? Center(child: Text('${st.countdown}', style: echo.text.displaySmall.copyWith(color: p.onAccent, fontSize: 30)))
              : st.phase == Phase.checking
                  ? Padding(padding: const EdgeInsets.all(26), child: CircularProgressIndicator(strokeWidth: 2.5, color: p.onAccent))
                  : Icon(icon, size: 30, color: p.onAccent),
        ),
        const SizedBox(height: 6),
        Text(label, style: echo.text.caption.copyWith(color: p.textPrimary, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

// ------------------------------------------------------------ settings ---

class _Settings extends ConsumerWidget {
  const _Settings({required this.lessonId, required this.favorite, required this.onFavorite});
  final String lessonId;
  final bool favorite;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final echo = context.echo;
    final p = echo.palette;
    final st = ref.watch(studioControllerProvider(lessonId));
    final ctl = ref.read(studioControllerProvider(lessonId).notifier);
    Widget row(String label, Widget control, {String? hint}) => Padding(
          padding: const EdgeInsets.only(bottom: Space.x4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label.toUpperCase(), style: echo.text.overline.copyWith(color: p.textTertiary)),
            if (hint != null) Text(hint, style: echo.text.caption.copyWith(color: p.textSecondary)),
            const SizedBox(height: Space.x2),
            control,
          ]),
        );
    String sec(int ms) => ms == 0 ? 'Off' : '${(ms / 1000).toStringAsFixed(ms % 1000 == 0 ? 0 : 1)} s';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      row(
        'Speed',
        Row(children: [
          EchoIconButton(icon: LucideIcons.minus, tooltip: 'Slower', onPressed: () => ctl.stepSpeed(-1)),
          SizedBox(width: 64, child: Text('${st.speed.toStringAsFixed(2)}×', textAlign: TextAlign.center, style: echo.text.mono)),
          EchoIconButton(icon: LucideIcons.plus, tooltip: 'Faster', onPressed: () => ctl.stepSpeed(1)),
        ]),
      ),
      row(
        'Plays per tap',
        SegmentedControl<int>(
          segments: const [1, 2, 3, 5, 0],
          value: st.repeats,
          labelBuilder: (n) => n == 0 ? 'Loop' : '$n×',
          onChanged: ctl.setRepeats,
        ),
      ),
      row(
        'Countdown',
        SegmentedControl<int>(segments: countdownChoices, value: st.countdownMs, labelBuilder: sec, onChanged: ctl.setCountdownMs),
        hint: 'Before recording starts',
      ),
      row(
        'Gap',
        SegmentedControl<int>(segments: TimingButton.gapChoices, value: st.gapMs, labelBuilder: sec, onChanged: ctl.setGapMs),
        hint: 'Between hearing the line and your turn',
      ),
      row(
        'Hints',
        Column(children: [
          for (final h in Hint.values)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.x2),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(h.label, style: echo.text.body),
                    Text(h.description, style: echo.text.caption.copyWith(color: p.textSecondary)),
                  ]),
                ),
                EchoSwitch(label: h.label, value: st.hint(h), onChanged: (v) => ctl.setHint(h, v)),
              ]),
            ),
        ]),
      ),
      row('Graph and text size', GraphZoom(zoom: st.graphZoom, onZoom: ctl.zoomGraph, onReset: () => ctl.setGraphZoom(1.0))),
      Wrap(spacing: Space.x2, runSpacing: Space.x2, children: [
        EchoButton(
          label: favorite ? 'Favourite' : 'Add to favourites',
          icon: LucideIcons.star,
          variant: favorite ? EchoButtonVariant.secondary : EchoButtonVariant.ghost,
          onPressed: onFavorite,
        ),
        if (st.takes.isNotEmpty)
          EchoButton(label: 'Undo last take', icon: LucideIcons.undo2, variant: EchoButtonVariant.ghost, onPressed: st.busy ? null : ctl.undoTake),
      ]),
    ]);
  }
}
