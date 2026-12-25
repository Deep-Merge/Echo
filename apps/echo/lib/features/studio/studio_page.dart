import 'dart:math' as math;

import 'package:drift/drift.dart' show OrderingMode, OrderingTerm, Value;
import 'package:echo_native/echo_native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/destinations.dart';
import '../../data/database_provider.dart';
import '../../data/db/database.dart' hide Comparison;
import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../platform/studio_audio.dart';
import '../library/library_page.dart' show editorPath;
import '../new_lesson/conversation_page.dart' show conversationEditPath;
import '../new_lesson/idiom_set_page.dart' show idiomEditPath;
import '../new_lesson/new_lesson_dialog.dart' show showNewLessonDialog;
import 'coach_panel.dart';
import 'idiom_heading.dart';
import 'save_sentence.dart';
import 'sentences_column.dart';
import 'melody_graph.dart';
import 'mock_conversation_view.dart';
import 'take_overlay.dart';
import 'studio_mobile.dart';
import 'studio_script.dart';
import 'studio_controller.dart';
import 'studio_data.dart';
import 'transport_bar.dart';
import 'turn_heading.dart';

String studioPath(String lessonId) => '${Destination.studio.path}/$lessonId';

/// The lesson the Studio item in the sidebar opens: the one practised or
/// opened most recently, else the newest that can be practised.
final resumeLessonProvider = FutureProvider.autoDispose<String?>((ref) async {
  final db = ref.watch(databaseProvider);
  final row =
      await (db.select(db.lessons)
            ..where((l) => l.status.isIn(const ['ready', 'needs_review']))
            ..orderBy([
              (l) => OrderingTerm(expression: l.lastOpenedAt, mode: OrderingMode.desc), // NULLs last
              (l) => OrderingTerm(expression: l.createdAt, mode: OrderingMode.desc),
            ])
            ..limit(1))
          .getSingleOrNull();
  return row?.id;
});

/// Studio: practice one lesson. Opened from the sidebar (no lesson named)
/// it resumes the last lesson; only with no lesson at all does it point to
/// the Library.
class StudioPage extends ConsumerWidget {
  const StudioPage({super.key, this.lessonId});
  final String? lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (lessonId != null) return StudioScreen(lessonId: lessonId!);
    final resume = ref.watch(resumeLessonProvider);
    if (resume.isLoading) return const SizedBox.shrink();
    final id = resume.value;
    if (id != null) return StudioScreen(key: ValueKey(id), lessonId: id);
    return PageScaffold(
      title: 'Studio',
      subtitle: 'Listen, imitate and compare, one sentence at a time.',
      child: EmptyState(
        icon: LucideIcons.audioWaveform,
        title: 'No lesson to practice yet',
        message:
            'Import an audio or video file. The Studio then opens the lesson you practised last, '
            'with the melody of each sentence under its words.',
        actions: [EchoButton(label: 'Import a file', icon: LucideIcons.fileAudio, variant: EchoButtonVariant.primary, onPressed: () => showNewLessonDialog(context))],
      ),
    );
  }
}

class StudioScreen extends ConsumerWidget {
  const StudioScreen({super.key, required this.lessonId});
  final String lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(studioLessonProvider(lessonId));
    return async.when(
      loading: () => const Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))),
      error: (e, _) => PageScaffold(
        title: 'Studio',
        child: EmptyState(
          icon: LucideIcons.fileX,
          title: "This lesson can't be practiced yet",
          message: e is StudioLoadError ? e.message : '$e',
          actions: [
            EchoButton(label: 'Back to Library', onPressed: () => context.go(Destination.library.path)),
            EchoButton(label: 'Open editor', onPressed: () => context.go(editorPath(lessonId))),
          ],
        ),
      ),
      data: (lesson) => _Studio(lesson: lesson),
    );
  }
}

class _Studio extends ConsumerStatefulWidget {
  const _Studio({required this.lesson});
  final StudioLesson lesson;

  @override
  ConsumerState<_Studio> createState() => _StudioState();
}

class _StudioState extends ConsumerState<_Studio> with SingleTickerProviderStateMixin {
  final _playhead = ValueNotifier<int?>(null);
  final _level = ValueNotifier<double>(0);
  final _focus = FocusNode(debugLabel: 'studio');

  /// The sentence list, slid in from the side; closed by default.
  bool? _showGroups;
  late final Ticker _ticker;
  late final StudioAudio? _audio;

  StudioController get _ctl => ref.read(studioControllerProvider(widget.lesson.lessonId).notifier);

  @override
  void initState() {
    super.initState();
    _audio = ref.read(studioAudioProvider);
    _ticker = createTicker((_) => _tick());
    // Remembered, so the Studio item in the sidebar comes back to this lesson.
    final db = ref.read(databaseProvider);
    (db.update(db.lessons)..where((l) => l.id.equals(widget.lesson.lessonId))).write(LessonsCompanion(lastOpenedAt: Value(DateTime.now().toUtc()))).ignore();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _playhead.dispose();
    _level.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _tick() {
    final a = _audio;
    if (a == null || !mounted) return;
    final st = ref.read(studioControllerProvider(widget.lesson.lessonId));
    if (st.phase == Phase.capture) {
      _level.value = math.min(1.0, math.max(a.takeCapturePeak(), _level.value * 0.85));
    }
    final pos = a.position();
    final ctl = _ctl;
    _playhead.value = pos.positionUs == null
        ? null
        : st.playing && st.source == PlaySource.together
        ? ctl.togetherRefUs(pos.positionUs!)
        : playheadRefUs(
            position: Slotted(pos.positionUs, isTake: pos.slot == Slot.take),
            take: ctl.latestTake,
            unitWords: ctl.wordsOf(ctl.unit),
          );
  }

  void _syncTicker(StudioState st) {
    final active = st.playing || st.busy;
    if (active && !_ticker.isActive) _ticker.start();
    if (!active && _ticker.isActive) {
      _ticker.stop();
      _playhead.value = null;
      _level.value = 0;
    }
  }

  Future<void> _toggleFavorite(bool favorite) async {
    final db = ref.read(databaseProvider);
    await (db.update(db.lessons)..where((l) => l.id.equals(widget.lesson.lessonId))).write(LessonsCompanion(favorite: Value(!favorite)));
  }

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final lesson = widget.lesson;
    final st = ref.watch(studioControllerProvider(lesson.lessonId));
    final ctl = _ctl;
    final take = ctl.latestTake;
    final status = ref.watch(unitStatusProvider(lesson)).value ?? const {};
    final favorite = ref.watch(_favoriteProvider(lesson.lessonId)).value ?? false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncTicker(ref.read(studioControllerProvider(lesson.lessonId)));
    });

    final bindings = <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.space): ctl.togglePlay,
      const SingleActivator(LogicalKeyboardKey.space, shift: true): () => ctl.togglePlay(PlaySource.mine),
      const SingleActivator(LogicalKeyboardKey.keyR): ctl.record,
      const SingleActivator(LogicalKeyboardKey.keyA): () => ctl.togglePlay(PlaySource.both),
      const SingleActivator(LogicalKeyboardKey.keyT): () => ctl.togglePlay(PlaySource.together),
      const SingleActivator(LogicalKeyboardKey.keyP): ctl.togglePlayLesson,
      const SingleActivator(LogicalKeyboardKey.keyC): ctl.startConversation,
      const SingleActivator(LogicalKeyboardKey.keyL): () {
        if (st.loop == null) ctl.setLoop(ctl.spanOf(ctl.unit));
        ctl.setRepeats(0);
        ctl.play();
      },
      // Sentence by sentence; thought groups on ↑ / ↓.
      const SingleActivator(LogicalKeyboardKey.arrowLeft): () => ctl.stepSentence(-1),
      const SingleActivator(LogicalKeyboardKey.arrowRight): () => ctl.stepSentence(1),
      const SingleActivator(LogicalKeyboardKey.arrowUp): () => ctl.stepGroup(-1),
      const SingleActivator(LogicalKeyboardKey.arrowDown): () => ctl.stepGroup(1),
      for (final (k, n) in [(LogicalKeyboardKey.digit1, 1), (LogicalKeyboardKey.digit2, 2), (LogicalKeyboardKey.digit3, 3), (LogicalKeyboardKey.digit4, 5), (LogicalKeyboardKey.digit5, 0)])
        SingleActivator(k): () => ctl.setRepeats(n),
      const SingleActivator(LogicalKeyboardKey.bracketLeft): () => ctl.stepSpeed(-1),
      const SingleActivator(LogicalKeyboardKey.bracketRight): () => ctl.stepSpeed(1),
      const SingleActivator(LogicalKeyboardKey.keyH): ctl.toggleHints,
      const SingleActivator(LogicalKeyboardKey.enter): ctl.start,
      const SingleActivator(LogicalKeyboardKey.escape): () {
        if (st.loop != null && !st.busy) return ctl.setLoop(null);
        ctl.cancel();
      },
      const SingleActivator(LogicalKeyboardKey.keyZ, control: true): ctl.undoTake,
      const SingleActivator(LogicalKeyboardKey.equal, control: true): () => ctl.zoomGraph(1),
      const SingleActivator(LogicalKeyboardKey.numpadAdd, control: true): () => ctl.zoomGraph(1),
      const SingleActivator(LogicalKeyboardKey.minus, control: true): () => ctl.zoomGraph(-1),
      const SingleActivator(LogicalKeyboardKey.numpadSubtract, control: true): () => ctl.zoomGraph(-1),
      const SingleActivator(LogicalKeyboardKey.digit0, control: true): () => ctl.setGraphZoom(1.0),
    };

    if (st.conversation != null) {
      return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter): ctl.finishAnswer,
          const SingleActivator(LogicalKeyboardKey.numpadEnter): ctl.finishAnswer,
          const SingleActivator(LogicalKeyboardKey.escape): ctl.endConversation,
          const SingleActivator(LogicalKeyboardKey.keyH): ctl.toggleMyLines,
          // From the report: once more.
          const SingleActivator(LogicalKeyboardKey.keyC): () {
            if (st.conversation?.done ?? false) ctl.startConversation();
          },
        },
        child: Focus(
          focusNode: _focus,
          autofocus: true,
          child: MockConversationView(lesson: lesson, state: st, controller: ctl, level: _level),
        ),
      );
    }

    final unit = ctl.unit;
    final cue = take?.coaching.primary;
    final flagged = cue == null || cue.positive ? const <int>{} : {...?cue.source?.words.map((i) => i + unit.first)};
    if (context.compact) {
      return CallbackShortcuts(
        bindings: bindings,
        child: Focus(
          focusNode: _focus,
          autofocus: true,
          child: MobileStudio(lesson: lesson, playhead: _playhead, level: _level, status: status, favorite: favorite, onFavorite: () => _toggleFavorite(favorite), flagged: flagged),
        ),
      );
    }
    final showGroups = _showGroups ?? false;
    final graph = MelodyGraph(
      lesson: lesson,
      state: st,
      controller: ctl,
      unit: unit,
      take: take,
      playhead: _playhead,
      header: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MelodyLegend(showTake: take != null && !st.concealed),
          const SizedBox(width: Space.x4),
          GraphZoom(zoom: st.graphZoom, onZoom: ctl.zoomGraph, onReset: () => ctl.setGraphZoom(1.0)),
        ],
      ),
    );

    return CallbackShortcuts(
      bindings: bindings,
      child: Focus(
        focusNode: _focus,
        autofocus: true,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapDown: (_) => _focus.requestFocus(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // The sentence list slides in from the side when asked for.
                    ClipRect(
                      child: AnimatedSize(
                        duration: echo.motion(Motion.medium),
                        curve: Motion.standard,
                        alignment: Alignment.centerLeft,
                        child: showGroups ? SentencesColumn(lesson: lesson, state: st, controller: ctl, status: status) : const SizedBox(width: 0),
                      ),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) {
                          // Wide: the assessment gets its own column beside the graph.
                          final wide = box.maxWidth >= context.scaled(1080);
                          final main = <Widget>[
                            IdiomHeading(lesson: lesson, sentence: st.sentence),
                            SavedHeading(lesson: lesson, sentence: st.sentence),
                            TurnHeading(lesson: lesson, state: st, controller: ctl),
                            // The sentence follows the graph's zoom: smaller to see more at once.
                            MediaQuery(
                              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(MediaQuery.textScalerOf(context).scale(16) / 16 * st.graphZoom)),
                              child: StudioScript(lesson: lesson, state: st, controller: ctl, unit: unit, playhead: _playhead, flagged: flagged),
                            ),
                            if (st.hints.isNotEmpty && !st.concealed) ...[const SizedBox(height: Space.x3), ScriptLegend(hints: st.hints)],
                            if (st.mode == PracticeMode.buildUp) ...[
                              const SizedBox(height: Space.x3),
                              Text('Step ${st.buildStep + 1} of ${ctl.buildSteps().length}: ${ctl.wordsOf(unit).map((w) => w.text).join(' ')}', style: echo.text.bodySecondary),
                            ],
                            const SizedBox(height: Space.x5),
                            Container(
                              decoration: BoxDecoration(
                                color: p.surface1,
                                borderRadius: Radii.card,
                                border: Border.all(color: p.lineSubtle),
                              ),
                              padding: const EdgeInsets.fromLTRB(Space.x5, Space.x4, Space.x5, Space.x3),
                              child: Stack(
                                children: [
                                  graph,
                                  if (st.phase == Phase.countdown)
                                    Positioned.fill(
                                      child: ColoredBox(
                                        color: p.surface1.withValues(alpha: 0.85),
                                        child: Center(
                                          child: Text('${st.countdown}', style: echo.text.display.copyWith(color: p.learner, fontSize: 64)),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (!wide) ...[const SizedBox(height: Space.x4), CoachPanel(state: st, controller: ctl, take: take)],
                            const SizedBox(height: Space.x4),
                            Text('Click a word to hear it · drag across the graph to loop words · double-click a word to repeat its group', style: echo.text.caption),
                          ];
                          if (!wide) {
                            return ListView(
                              padding: const EdgeInsets.fromLTRB(Space.x6, Space.x5, Space.x6, Space.x5),
                              children: [
                                _header(context, st, ctl, showGroups, status),
                                const SizedBox(height: Space.x6),
                                ...main,
                              ],
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(padding: const EdgeInsets.fromLTRB(Space.x6, Space.x5, Space.x6, 0), child: _header(context, st, ctl, showGroups, status)),
                              Expanded(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      child: ListView(padding: const EdgeInsets.fromLTRB(Space.x6, Space.x6, Space.x5, Space.x5), children: main),
                                    ),
                                    Container(
                                      width: context.scaled(380).clamp(360, 520).toDouble(),
                                      margin: const EdgeInsets.fromLTRB(0, Space.x6, Space.x6, Space.x5),
                                      decoration: BoxDecoration(
                                        color: p.surface1,
                                        borderRadius: Radii.card,
                                        border: Border.all(color: p.lineSubtle),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: Radii.card,
                                        child: ListView(
                                          padding: const EdgeInsets.all(Space.x5),
                                          children: [AssessmentPanel(state: st, controller: ctl, take: take)],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              TransportBar(state: st, controller: ctl, hasTake: take != null, level: _level, favorite: favorite, onFavorite: () => _toggleFavorite(favorite)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, StudioState st, StudioController ctl, bool showGroups, Map<String, UnitStatus> status) {
    final echo = context.echo;
    final p = echo.palette;
    final lesson = widget.lesson;
    final s = lesson.sentences[st.sentence];
    final speaker = s.speakerId == null ? null : lesson.speakerLabels[s.speakerId];
    final title = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          EchoIconButton(
            icon: LucideIcons.arrowLeft,
            tooltip: lesson.group ? 'Back to Review' : 'Back to Library',
            onPressed: () => context.go(lesson.group ? Destination.review.path : Destination.library.path),
          ),
          const SizedBox(width: Space.x2),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lesson.title.toUpperCase(),
                  style: echo.text.overline.copyWith(color: p.textTertiary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: Space.x1),
                Wrap(
                  spacing: Space.x3,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          for (final (text, muted) in whereInLesson(lesson, st.sentence))
                            TextSpan(
                              text: text,
                              style: muted ? echo.text.displaySmall.copyWith(color: p.textTertiary) : echo.text.displaySmall,
                            ),
                        ],
                      ),
                    ),
                    if (speaker != null) Pill(speaker, dot: true),
                    SaveSentenceButton(lesson: lesson, sentence: st.sentence),
                    // Sentence by sentence, next to where it says which one.
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        EchoButton(
                          label: 'Previous',
                          icon: LucideIcons.chevronLeft,
                          size: EchoButtonSize.small,
                          tooltip: lesson.isConversation ? 'Your previous line (←)' : 'Previous sentence (←)',
                          onPressed: st.busy || !ctl.canStep(-1) ? null : () => ctl.stepSentence(-1),
                        ),
                        const SizedBox(width: Space.x2),
                        EchoButton(
                          label: 'Next',
                          trailingIcon: LucideIcons.chevronRight,
                          size: EchoButtonSize.small,
                          tooltip: lesson.isConversation ? 'Your next line (→)' : 'Next sentence (→)',
                          onPressed: st.busy || !ctl.canStep(1) ? null : () => ctl.stepSentence(1),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
    final controls = Wrap(
      spacing: Space.x2,
      runSpacing: Space.x2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SegmentedControl<PracticeMode>(segments: PracticeMode.values, value: st.mode, labelBuilder: (m) => m.label, onChanged: st.busy ? null : ctl.setMode),
        HintsButton(state: st, controller: ctl),
        if (lesson.isConversation && lesson.myLines.isNotEmpty)
          EchoButton(
            label: 'Mock conversation',
            icon: LucideIcons.messagesSquare,
            shortcut: 'C',
            // Once every line has been practised, this is the next step.
            variant: lesson.myLines.every((i) => status.containsKey(lesson.keyOf(i))) ? EchoButtonVariant.learner : EchoButtonVariant.secondary,
            tooltip: 'The whole conversation: hear their lines and answer each one without the script, then get a report',
            onPressed: st.busy ? null : ctl.startConversation,
          ),
        EchoButton(
          label: 'Sentences',
          icon: showGroups ? LucideIcons.panelLeftClose : LucideIcons.listOrdered,
          variant: showGroups ? EchoButtonVariant.secondary : EchoButtonVariant.ghost,
          onPressed: () => setState(() => _showGroups = !showGroups),
        ),
        if (st.loop != null) EchoButton(label: 'Clear loop', icon: LucideIcons.x, size: EchoButtonSize.small, variant: EchoButtonVariant.ghost, shortcut: 'Esc', onPressed: () => ctl.setLoop(null)),
        if (lesson.group)
          const SizedBox.shrink()
        else if (lesson.isConversation)
          EchoButton(
            label: 'Edit conversation',
            icon: LucideIcons.squarePen,
            variant: EchoButtonVariant.ghost,
            tooltip: 'Change or add lines, then voice it again; your practice is kept',
            onPressed: st.busy ? null : () => context.go(conversationEditPath(lesson.lessonId)),
          )
        else if (lesson.isIdioms)
          EchoIconButton(icon: LucideIcons.quote, tooltip: 'Edit idioms', onPressed: () => context.go(idiomEditPath(lesson.lessonId))),
        if (!lesson.group) EchoIconButton(icon: LucideIcons.pencil, tooltip: 'Edit lesson', onPressed: () => context.go(editorPath(lesson.lessonId))),
      ],
    );
    return Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: Space.x4, runSpacing: Space.x3, children: [title, controls]);
  }
}

/// Which hints show before you speak: each on its own, or all off with H.
class HintsButton extends StatelessWidget {
  const HintsButton({super.key, required this.state, required this.controller});
  final StudioState state;
  final StudioController controller;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final n = state.hints.length;
    return MenuAnchor(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(p.surface2),
        side: WidgetStatePropertyAll(BorderSide(color: p.lineStrong)),
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: Radii.input)),
      ),
      menuChildren: [
        for (final h in Hint.values)
          CheckboxMenuButton(
            value: state.hint(h),
            onChanged: (v) => controller.setHint(h, v ?? false),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.x1),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(h.label, style: echo.text.body),
                  Text(h.description, style: echo.text.caption),
                ],
              ),
            ),
          ),
        const Divider(height: 1),
        MenuItemButton(
          leadingIcon: Icon(n == 0 ? LucideIcons.eye : LucideIcons.eyeOff, size: 16, color: p.textSecondary),
          trailingIcon: Text('H', style: echo.text.mono.copyWith(color: p.textTertiary)),
          onPressed: controller.toggleHints,
          child: Text(n == 0 ? 'Show hints' : 'Hide all hints, just read', style: echo.text.body),
        ),
      ],
      builder: (context, menu, _) => Tooltip(
        message: n == 0 ? 'Show hints (H)' : 'Hints (H hides all)',
        child: EchoButton(
          label: n == 0 ? 'Hints off' : (n == Hint.values.length ? 'Hints' : 'Hints $n/${Hint.values.length}'),
          icon: n == 0 ? LucideIcons.eyeOff : LucideIcons.eye,
          variant: EchoButtonVariant.ghost,
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        ),
      ),
    );
  }
}

final _favoriteProvider = StreamProvider.autoDispose.family<bool, String>((ref, lessonId) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).watchSingleOrNull().map((l) => l?.favorite ?? false);
});
