// The Studio on a phone held upright. Calm and compact: a one-line header
// with the mode as a chip; the sentence before and after the one you
// practise, dimmed; the melody; the result as one strip that opens the whole
// assessment; and a slim bar with Original, the record button and Mine.
// Swipe the sentence to move on; pinch with two fingers to zoom.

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
import '../new_lesson/conversation_page.dart' show conversationEditPath;
import '../new_lesson/idiom_set_page.dart' show idiomEditPath;
import 'coach_panel.dart';
import 'idiom_heading.dart';
import 'turn_heading.dart';
import 'melody_graph.dart';
import 'save_sentence.dart';
import 'sentences_column.dart';
import 'studio_controller.dart';
import 'studio_data.dart';
import 'studio_script.dart';
import 'transport_bar.dart' show TimingButton;

/// What each practice mode is for, in a line.
String modePurpose(PracticeMode m) => switch (m) {
  PracticeMode.listen => 'Hear the line and follow its melody. No recording.',
  PracticeMode.echo => 'Hear it, then say it the same way right after.',
  PracticeMode.buildUp => 'Start with the last words, add more each time.',
  PracticeMode.blindRecall => 'Say it from memory. The words show after your take.',
};

class MobileStudio extends ConsumerStatefulWidget {
  const MobileStudio({super.key, required this.lesson, required this.playhead, required this.level, required this.status, required this.favorite, required this.onFavorite, required this.flagged});

  final StudioLesson lesson;
  final ValueNotifier<int?> playhead;
  final ValueNotifier<double> level;
  final Map<String, UnitStatus> status;
  final bool favorite;
  final VoidCallback onFavorite;
  final Set<int> flagged;

  @override
  ConsumerState<MobileStudio> createState() => _MobileStudioState();
}

class _MobileStudioState extends ConsumerState<MobileStudio> {
  // Two-finger pinch: the fingers down now, and the zoom and spread when the
  // second one landed.
  final _fingers = <int, Offset>{};
  double? _pinchFrom;
  double _zoomFrom = 1;

  StudioController get _ctl => ref.read(studioControllerProvider(widget.lesson.lessonId).notifier);

  double _spread() {
    final v = _fingers.values.toList();
    return (v[0] - v[1]).distance;
  }

  void _down(PointerDownEvent e) {
    _fingers[e.pointer] = e.position;
    if (_fingers.length == 2) {
      _pinchFrom = _spread();
      _zoomFrom = ref.read(studioControllerProvider(widget.lesson.lessonId)).graphZoom;
      setState(() {}); // stops the page scrolling while pinching
    }
  }

  void _move(PointerMoveEvent e) {
    if (!_fingers.containsKey(e.pointer)) return;
    _fingers[e.pointer] = e.position;
    final from = _pinchFrom;
    if (_fingers.length != 2 || from == null || from < 10) return;
    final target = _zoomFrom * _spread() / from;
    // The nearest of the zoom steps, so it matches the buttons and is kept.
    final step = graphZooms.reduce((a, b) => (a - target).abs() <= (b - target).abs() ? a : b);
    _ctl.setGraphZoom(step);
  }

  void _up(PointerEvent e) {
    _fingers.remove(e.pointer);
    if (_fingers.length < 2 && _pinchFrom != null) setState(() => _pinchFrom = null);
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final lesson = widget.lesson;
    final st = ref.watch(studioControllerProvider(lesson.lessonId));
    final ctl = _ctl;
    final take = ctl.latestTake;
    final unit = ctl.unit;

    void swipe(DragEndDetails d) {
      final v = d.primaryVelocity ?? 0;
      if (st.busy || v.abs() < 250) return;
      ctl.stepSentence(v < 0 ? 1 : -1);
    }

    String textOf(int i) => lesson.sentences[i].words.map((w) => w.text).join(' ');

    return ColoredBox(
      color: p.bgRaised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(lesson: lesson, state: st, controller: ctl, status: widget.status, favorite: widget.favorite, onFavorite: widget.onFavorite),
          Expanded(
            child: Listener(
              onPointerDown: _down,
              onPointerMove: _move,
              onPointerUp: _up,
              onPointerCancel: _up,
              child: ListView(
                physics: _pinchFrom != null ? const NeverScrollableScrollPhysics() : null,
                padding: const EdgeInsets.fromLTRB(Space.x4, Space.x2, Space.x4, Space.x4),
                children: [
                  if (lesson.step(st.sentence, -1) case final k? when !lesson.isConversation || lesson.cueOf(st.sentence) == null)
                    _Neighbour(text: textOf(k), up: true, onTap: st.busy ? null : () => ctl.stepSentence(-1)),
                  const SizedBox(height: Space.x2),
                  IdiomHeading(lesson: lesson, sentence: st.sentence, compact: true),
                  SavedHeading(lesson: lesson, sentence: st.sentence, compact: true),
                  TurnHeading(lesson: lesson, state: st, controller: ctl, compact: true),
                  GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onHorizontalDragEnd: swipe,
                    child: MediaQuery(
                      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(MediaQuery.textScalerOf(context).scale(16) / 16 * 0.66 * st.graphZoom)),
                      child: StudioScript(lesson: lesson, state: st, controller: ctl, unit: unit, playhead: widget.playhead, flagged: widget.flagged),
                    ),
                  ),
                  if (st.mode == PracticeMode.buildUp) ...[
                    const SizedBox(height: Space.x1),
                    Text('Step ${st.buildStep + 1} of ${ctl.buildSteps().length}: ${ctl.wordsOf(unit).map((w) => w.text).join(' ')}', style: echo.text.caption.copyWith(color: p.textSecondary)),
                  ],
                  const SizedBox(height: Space.x2),
                  if (lesson.step(st.sentence, 1) case final k?) _Neighbour(text: textOf(k), up: false, onTap: st.busy ? null : () => ctl.stepSentence(1)),
                  const SizedBox(height: Space.x3),
                  Container(
                    decoration: BoxDecoration(
                      color: p.surface1,
                      borderRadius: Radii.card,
                      border: Border.all(color: p.lineSubtle),
                    ),
                    padding: const EdgeInsets.fromLTRB(Space.x3, Space.x2, Space.x3, Space.x1),
                    child: Stack(
                      children: [
                        MelodyGraph(
                          lesson: lesson,
                          state: st,
                          controller: ctl,
                          unit: unit,
                          take: take,
                          playhead: widget.playhead,
                          plotScale: 0.68,
                          header: MelodyLegend(showTake: take != null && !st.concealed),
                        ),
                        if (st.phase == Phase.countdown)
                          Positioned.fill(
                            child: ColoredBox(
                              color: p.surface1.withValues(alpha: 0.85),
                              child: Center(
                                child: Text('${st.countdown}', style: echo.text.display.copyWith(color: p.learner, fontSize: 56)),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Space.x3),
                  if (st.busy || take == null) _StatusLine(state: st) else _ResultStrip(lessonId: lesson.lessonId),
                  if (!st.busy) ...[
                    const SizedBox(height: Space.x2),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: Space.x2,
                        runSpacing: Space.x2,
                        children: [
                          if (take != null)
                            EchoButton(
                              label: st.playing && st.source == PlaySource.together ? 'Stop' : 'Play together',
                              icon: st.playing && st.source == PlaySource.together ? LucideIcons.square : LucideIcons.layers,
                              size: EchoButtonSize.small,
                              variant: EchoButtonVariant.secondary,
                              tooltip: 'The original and my take at the same time',
                              onPressed: () => ctl.togglePlay(PlaySource.together),
                            ),
                          if (lesson.isConversation && lesson.myLines.isNotEmpty)
                            EchoButton(
                              label: 'Mock conversation',
                              icon: LucideIcons.messagesSquare,
                              size: EchoButtonSize.small,
                              variant: lesson.myLines.every((i) => widget.status.containsKey(lesson.keyOf(i))) ? EchoButtonVariant.learner : EchoButtonVariant.secondary,
                              tooltip: 'Their lines play; answer each without the script',
                              onPressed: ctl.startConversation,
                            ),
                          EchoButton(
                            label: st.playing && st.source == PlaySource.lesson ? 'Stop lesson' : 'Play lesson',
                            icon: st.playing && st.source == PlaySource.lesson ? LucideIcons.square : LucideIcons.listRestart,
                            size: EchoButtonSize.small,
                            variant: st.playing && st.source == PlaySource.lesson ? EchoButtonVariant.primary : EchoButtonVariant.secondary,
                            tooltip: 'Every sentence in turn, over and over',
                            onPressed: ctl.togglePlayLesson,
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (st.loop != null) ...[
                    const SizedBox(height: Space.x2),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: EchoButton(label: 'Clear loop', icon: LucideIcons.x, size: EchoButtonSize.small, variant: EchoButtonVariant.ghost, onPressed: () => ctl.setLoop(null)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          _Transport(state: st, controller: ctl, hasTake: take != null, level: widget.level),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------------- top ---

class _Header extends StatelessWidget {
  const _Header({required this.lesson, required this.state, required this.controller, required this.status, required this.favorite, required this.onFavorite});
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
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.x1, Space.x1, Space.x2, Space.x2),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.lineSubtle)),
      ),
      child: Row(
        children: [
          EchoIconButton(
            icon: LucideIcons.arrowLeft,
            tooltip: lesson.group ? 'Back to Review' : 'Back to Library',
            size: 40,
            iconSize: 20,
            onPressed: () => context.go(lesson.group ? Destination.review.path : Destination.library.path),
          ),
          Expanded(
            child: Pressable(
              onPressed: () => _sentences(context),
              semanticLabel: '${lesson.title}, ${whereInLesson(lesson, st.sentence).map((e) => e.$1).join()}. Show all sentences',
              builder: (context, s) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lesson.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: echo.text.label.copyWith(fontSize: 15)),
                  Row(
                    children: [
                      Text(whereInLesson(lesson, st.sentence).map((e) => e.$1).join(), style: echo.text.caption.copyWith(color: p.textSecondary)),
                      Icon(LucideIcons.chevronDown, size: 14, color: p.textTertiary),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SaveSentenceButton(lesson: lesson, sentence: st.sentence, size: 40, iconSize: 20),
          _ModeChip(state: st, controller: controller),
          EchoIconButton(
            icon: LucideIcons.slidersHorizontal,
            tooltip: 'Practice settings',
            size: 40,
            iconSize: 20,
            onPressed: () => showEchoSheet<void>(
              context,
              title: 'Practice settings',
              builder: (_) => _Settings(
                lessonId: lesson.lessonId,
                edit: lesson.isConversation
                    ? ('Edit conversation', LucideIcons.squarePen, conversationEditPath(lesson.lessonId))
                    : lesson.isIdioms
                    ? ('Edit idioms', LucideIcons.quote, idiomEditPath(lesson.lessonId))
                    : null,
                favorite: favorite,
                onFavorite: onFavorite,
              ),
            ),
          ),
        ],
      ),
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

/// The practice mode; tap for the four, each with what it is for.
class _ModeChip extends StatelessWidget {
  const _ModeChip({required this.state, required this.controller});
  final StudioState state;
  final StudioController controller;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Pressable(
      onPressed: state.busy
          ? null
          : () => showEchoSheet<void>(
              context,
              title: 'Practice mode',
              builder: (sheet) => Column(
                children: [
                  for (final m in PracticeMode.values)
                    Pressable(
                      onPressed: () {
                        controller.setMode(m);
                        Navigator.of(sheet).pop();
                      },
                      semanticLabel: m.label,
                      isToggled: m == state.mode,
                      builder: (context, s) => Container(
                        margin: const EdgeInsets.only(bottom: Space.x2),
                        padding: const EdgeInsets.all(Space.x4),
                        decoration: BoxDecoration(color: m == state.mode ? p.referenceSoft : p.surface2, borderRadius: Radii.card),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(m.label, style: echo.text.label.copyWith(color: m == state.mode ? p.reference : p.textPrimary)),
                                  const SizedBox(height: 2),
                                  Text(modePurpose(m), style: echo.text.caption.copyWith(color: p.textSecondary)),
                                ],
                              ),
                            ),
                            if (m == state.mode) Icon(LucideIcons.check, size: 18, color: p.reference),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
      semanticLabel: 'Practice mode: ${state.mode.label}',
      builder: (context, s) => Container(
        height: 32,
        padding: const EdgeInsets.only(left: Space.x3, right: Space.x2),
        decoration: BoxDecoration(color: p.referenceSoft, borderRadius: Radii.pill),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(state.mode.label, style: echo.text.label.copyWith(fontSize: 13, color: p.reference)),
            const SizedBox(width: 2),
            Icon(LucideIcons.chevronDown, size: 16, color: p.reference),
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------------- middle ---

/// The sentence before or after, dimmed, one line; tap to go there.
class _Neighbour extends StatelessWidget {
  const _Neighbour({required this.text, required this.up, required this.onTap});
  final String text;
  final bool up;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    return Pressable(
      onPressed: onTap,
      semanticLabel: up ? 'Previous sentence: $text' : 'Next sentence: $text',
      builder: (context, s) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Icon(up ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 14, color: p.textTertiary),
            const SizedBox(width: Space.x1),
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: echo.text.bodySecondary.copyWith(color: p.textTertiary, fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Before a take, and while one runs: what happens now, in a line.
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.state});
  final StudioState state;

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
        PracticeMode.listen => ('Listen', 'Tap the button below and follow the line.', p.reference),
        PracticeMode.echo => ('Your turn', 'Tap the mic: hear the line, then say it the same way.', p.learner),
        PracticeMode.buildUp => ('Build it up', 'Tap the mic: the last words first, then more each time.', p.learner),
        PracticeMode.blindRecall => ('From memory', 'Tap the mic and say the line without looking.', p.learner),
      },
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.x1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 7),
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
          ),
          const SizedBox(width: Space.x2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '$title  ', style: echo.text.label),
                      TextSpan(
                        text: message,
                        style: echo.text.caption.copyWith(color: p.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (state.notice != null && !state.busy) ...[const SizedBox(height: Space.x1), Text(state.notice!, style: echo.text.caption.copyWith(color: p.caution))],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// After a take: the match and the one thing to fix, in one strip; tap for
/// the whole assessment.
class _ResultStrip extends ConsumerWidget {
  const _ResultStrip({required this.lessonId});
  final String lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final echo = context.echo;
    final p = echo.palette;
    final ctl = ref.read(studioControllerProvider(lessonId).notifier);
    ref.watch(studioControllerProvider(lessonId));
    final take = ctl.latestTake!;
    final score = scoreTake(take.comparison, take.coaching, content: take.content);
    final cue = take.coaching.primary;
    return Pressable(
      onPressed: () => _open(context),
      semanticLabel: 'Assessment: ${score.band}. Open the details',
      builder: (context, s) => Container(
        padding: const EdgeInsets.fromLTRB(Space.x3, Space.x3, Space.x2, Space.x3),
        decoration: BoxDecoration(
          color: s.pressed ? p.surface2 : p.surface1,
          borderRadius: Radii.card,
          border: Border.all(color: p.lineSubtle),
        ),
        child: Row(
          children: [
            ScoreRing(score: score, size: 48),
            const SizedBox(width: Space.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(score.band, style: echo.text.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: cue.positive ? 'Next  ' : 'Fix  ',
                          style: echo.text.caption.copyWith(color: cue.positive ? p.success : p.learner, fontWeight: FontWeight.w700),
                        ),
                        TextSpan(
                          text: cue.observation,
                          style: echo.text.caption.copyWith(color: p.textSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (cue.refEndUs > cue.refStartUs) EchoIconButton(icon: LucideIcons.volume2, tooltip: 'Hear it in the original', size: 36, onPressed: () => ctl.hearOriginal(cue)),
            Icon(LucideIcons.chevronUp, size: 18, color: p.textTertiary),
          ],
        ),
      ),
    );
  }

  void _open(BuildContext context) => showEchoSheet<void>(
    context,
    expand: true,
    builder: (sheet) => Consumer(
      builder: (context, ref, _) {
        final st = ref.watch(studioControllerProvider(lessonId));
        final ctl = ref.read(studioControllerProvider(lessonId).notifier);
        // A new round started from the sheet (Try again): back to the Studio.
        if (st.busy) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (Navigator.of(sheet).canPop()) Navigator.of(sheet).pop();
          });
        }
        return AssessmentPanel(state: st, controller: ctl, take: ctl.latestTake);
      },
    ),
  );
}

// -------------------------------------------------------------- bottom ---

/// Original, the record button and Mine, in one slim bar.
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
      decoration: BoxDecoration(
        color: p.bgRaised,
        border: Border(top: BorderSide(color: p.lineSubtle)),
      ),
      padding: const EdgeInsets.fromLTRB(Space.x4, Space.x2, Space.x4, Space.x2),
      child: Row(
        children: [
          Expanded(
            child: _PlayPill(
              label: playing(PlaySource.original) ? 'Stop' : 'Original',
              icon: playing(PlaySource.original) ? LucideIcons.square : LucideIcons.play,
              color: p.reference,
              soft: p.referenceSoft,
              onPressed: st.busy && !playing(PlaySource.original) ? null : () => controller.togglePlay(),
            ),
          ),
          const SizedBox(width: Space.x4),
          _RecordButton(state: st, controller: controller, level: level),
          const SizedBox(width: Space.x4),
          Expanded(
            child: _PlayPill(
              label: playing(PlaySource.mine) ? 'Stop' : 'Mine',
              icon: playing(PlaySource.mine) ? LucideIcons.square : LucideIcons.play,
              color: p.learner,
              soft: p.learnerSoft,
              onPressed: !hasTake || st.busy && !playing(PlaySource.mine) ? null : () => controller.togglePlay(PlaySource.mine),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayPill extends StatelessWidget {
  const _PlayPill({required this.label, required this.icon, required this.color, required this.soft, required this.onPressed});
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
      pressScale: 0.96,
      builder: (context, s) => Container(
        height: 44,
        decoration: BoxDecoration(color: on ? soft : p.surface2, borderRadius: Radii.pill),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: on ? color : p.textTertiary),
            const SizedBox(width: Space.x2),
            Text(label, style: echo.text.label.copyWith(color: on ? p.textPrimary : p.textTertiary)),
          ],
        ),
      ),
    );
  }
}

/// The round (in Echo: hear the line, then say it); Stop while it runs.
class _RecordButton extends StatelessWidget {
  const _RecordButton({required this.state, required this.controller, required this.level});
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
      Phase.preview => ('Stop listening', LucideIcons.x, p.reference, controller.cancel),
      Phase.countdown => ('Cancel', LucideIcons.x, p.learner, controller.cancel),
      Phase.checking => ('Comparing', LucideIcons.loader, p.learner, null),
      _ => switch (st.mode) {
        PracticeMode.listen => ('Listen', LucideIcons.headphones, p.reference, controller.start),
        PracticeMode.blindRecall => ('Speak', LucideIcons.mic, p.record, controller.start),
        _ => ('Listen & speak', LucideIcons.mic, p.record, controller.start),
      },
    };
    return Tooltip(
      message: label,
      child: Pressable(
        onPressed: onTap,
        semanticLabel: label,
        pressScale: 0.94,
        builder: (context, s) => ValueListenableBuilder<double>(
          valueListenable: level,
          builder: (context, v, child) {
            final glow = st.phase == Phase.capture ? 3 + 10 * math.sqrt(v.clamp(0.0, 1.0)) : 0.0;
            return Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: color.withValues(alpha: 0.30), blurRadius: 14, offset: const Offset(0, 4)),
                  if (glow > 0) BoxShadow(color: color.withValues(alpha: 0.30), spreadRadius: glow),
                ],
              ),
              child: child,
            );
          },
          child: st.phase == Phase.countdown
              ? Center(
                  child: Text('${st.countdown}', style: echo.text.displaySmall.copyWith(color: p.onAccent, fontSize: 24)),
                )
              : st.phase == Phase.checking
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: p.onAccent),
                )
              : Icon(icon, size: 26, color: p.onAccent),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ settings ---

class _Settings extends ConsumerWidget {
  const _Settings({required this.lessonId, required this.edit, required this.favorite, required this.onFavorite});
  final String lessonId;

  /// A lesson voiced from idioms or a conversation, edited from here: the
  /// button's label and icon, and where it goes.
  final (String, IconData, String)? edit;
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: echo.text.overline.copyWith(color: p.textTertiary)),
          if (hint != null) Text(hint, style: echo.text.caption.copyWith(color: p.textSecondary)),
          const SizedBox(height: Space.x2),
          control,
        ],
      ),
    );
    String sec(int ms) => ms == 0 ? 'Off' : '${(ms / 1000).toStringAsFixed(ms % 1000 == 0 ? 0 : 1)} s';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row(
          'Speed',
          Row(
            children: [
              EchoIconButton(icon: LucideIcons.minus, tooltip: 'Slower', onPressed: () => ctl.stepSpeed(-1)),
              SizedBox(
                width: 64,
                child: Text('${st.speed.toStringAsFixed(2)}×', textAlign: TextAlign.center, style: echo.text.mono),
              ),
              EchoIconButton(icon: LucideIcons.plus, tooltip: 'Faster', onPressed: () => ctl.stepSpeed(1)),
            ],
          ),
        ),
        row('Plays per tap', SegmentedControl<int>(segments: const [1, 2, 3, 5, 0], value: st.repeats, labelBuilder: (n) => n == 0 ? 'Loop' : '$n×', onChanged: ctl.setRepeats)),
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
          Column(
            children: [
              for (final h in Hint.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.x2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(h.label, style: echo.text.body),
                            Text(h.description, style: echo.text.caption.copyWith(color: p.textSecondary)),
                          ],
                        ),
                      ),
                      EchoSwitch(label: h.label, value: st.hint(h), onChanged: (v) => ctl.setHint(h, v)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        row('Graph and text size', GraphZoom(zoom: st.graphZoom, onZoom: ctl.zoomGraph, onReset: () => ctl.setGraphZoom(1.0))),
        Wrap(
          spacing: Space.x2,
          runSpacing: Space.x2,
          children: [
            EchoButton(label: favorite ? 'Favourite' : 'Add to favourites', icon: LucideIcons.star, variant: favorite ? EchoButtonVariant.secondary : EchoButtonVariant.ghost, onPressed: onFavorite),
            if (st.takes.isNotEmpty) EchoButton(label: 'Undo last take', icon: LucideIcons.undo2, variant: EchoButtonVariant.ghost, onPressed: st.busy ? null : ctl.undoTake),
            if (edit case (final label, final icon, final path))
              EchoButton(
                label: label,
                icon: icon,
                variant: EchoButtonVariant.ghost,
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.go(path);
                },
              ),
          ],
        ),
      ],
    );
  }
}
