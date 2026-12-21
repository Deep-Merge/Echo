import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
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
import 'coach_panel.dart';
import 'groups_column.dart';
import 'stage.dart';
import 'studio_controller.dart';
import 'studio_data.dart';
import 'transport_bar.dart';

String studioPath(String lessonId) => '${Destination.studio.path}/$lessonId';

/// Studio: practice one lesson, or a pointer to the Library when none is open.
class StudioPage extends StatelessWidget {
  const StudioPage({super.key, this.lessonId});
  final String? lessonId;

  @override
  Widget build(BuildContext context) {
    if (lessonId != null) return StudioScreen(lessonId: lessonId!);
    return PageScaffold(
      title: 'Studio',
      subtitle: 'Listen, imitate and compare, one speaking group at a time.',
      child: EmptyState(
        icon: LucideIcons.audioWaveform,
        title: 'Open a lesson to practice',
        message:
            'Choose a lesson from the Library. Each phrase appears with its pitch curve '
            'directly under the words, so you can see and hear the melody together.',
        actions: [
          EchoButton(
            label: 'Go to Library',
            icon: LucideIcons.libraryBig,
            variant: EchoButtonVariant.primary,
            onPressed: () => context.go(Destination.library.path),
          ),
          EchoButton(label: 'Audio lab', icon: LucideIcons.flaskConical, onPressed: () => context.go(Destination.diagnostics.path)),
        ],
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

  /// The learner's choice; null follows the window width.
  bool? _showGroups;
  late final Ticker _ticker;
  late final StudioAudio? _audio;

  StudioController get _ctl => ref.read(studioControllerProvider(widget.lesson.lessonId).notifier);

  @override
  void initState() {
    super.initState();
    _audio = ref.read(studioAudioProvider);
    _ticker = createTicker((_) => _tick());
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
        : playheadRefUs(
            position: Slotted(pos.positionUs, isTake: pos.slot == Slot.take),
            take: ctl.latestTake,
            view: st.view,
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
    final status = ref.watch(unitStatusProvider(lesson.revisionId)).value ?? const {};
    final favorite = ref.watch(_favoriteProvider(lesson.lessonId)).value ?? false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncTicker(ref.read(studioControllerProvider(lesson.lessonId)));
    });

    final bindings = <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.space): ctl.togglePlay,
      const SingleActivator(LogicalKeyboardKey.keyR): ctl.record,
      const SingleActivator(LogicalKeyboardKey.keyA): ctl.cycleSource,
      const SingleActivator(LogicalKeyboardKey.keyL): () {
        if (st.loop == null) ctl.setLoop(ctl.spanOf(ctl.unit));
        ctl.setRepeats(0);
        ctl.play();
      },
      const SingleActivator(LogicalKeyboardKey.arrowLeft): () => ctl.stepGroup(-1),
      const SingleActivator(LogicalKeyboardKey.arrowRight): () => ctl.stepGroup(1),
      const SingleActivator(LogicalKeyboardKey.arrowUp): () => ctl.stepSentence(-1),
      const SingleActivator(LogicalKeyboardKey.arrowDown): () => ctl.stepSentence(1),
      for (final (k, n) in [
        (LogicalKeyboardKey.digit1, 1),
        (LogicalKeyboardKey.digit2, 2),
        (LogicalKeyboardKey.digit3, 3),
        (LogicalKeyboardKey.digit4, 5),
        (LogicalKeyboardKey.digit5, 0),
      ])
        SingleActivator(k): () => ctl.setRepeats(n),
      const SingleActivator(LogicalKeyboardKey.bracketLeft): () => ctl.stepSpeed(-1),
      const SingleActivator(LogicalKeyboardKey.bracketRight): () => ctl.stepSpeed(1),
      const SingleActivator(LogicalKeyboardKey.keyH): ctl.toggleHints,
      const SingleActivator(LogicalKeyboardKey.keyS): ctl.toggleView,
      const SingleActivator(LogicalKeyboardKey.enter): ctl.start,
      const SingleActivator(LogicalKeyboardKey.escape): () {
        if (st.loop != null && !st.busy) return ctl.setLoop(null);
        ctl.cancel();
      },
      const SingleActivator(LogicalKeyboardKey.keyZ, control: true): ctl.undoTake,
    };

    final sentenceCount = lesson.sentences.length;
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
                child: LayoutBuilder(
                  builder: (context, box) {
                    // Narrow windows give the stage the room; the groups fold away.
                    final showGroups = _showGroups ?? box.maxWidth >= 1100;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (showGroups) GroupsColumn(lesson: lesson, state: st, controller: ctl, status: status),
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(Space.x5, Space.x5, Space.x5, Space.x6),
                            children: [
                              Row(
                                children: [
                                  EchoIconButton(
                                    icon: LucideIcons.arrowLeft,
                                    tooltip: 'Back to Library',
                                    onPressed: () => context.go(Destination.library.path),
                                  ),
                                  EchoIconButton(
                                    icon: showGroups ? LucideIcons.panelLeftClose : LucideIcons.panelLeftOpen,
                                    tooltip: showGroups ? 'Hide groups' : 'Show groups',
                                    onPressed: () => setState(() => _showGroups = !showGroups),
                                  ),
                                  const SizedBox(width: Space.x2),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'SENTENCE ${st.sentence + 1} OF $sentenceCount · ${st.mode.label.toUpperCase()} MODE',
                                          style: echo.text.overline.copyWith(color: p.textTertiary),
                                        ),
                                        Text(lesson.title, style: echo.text.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                                      ],
                                    ),
                                  ),
                                  EchoIconButton(
                                    icon: LucideIcons.pencil,
                                    tooltip: 'Edit lesson',
                                    onPressed: () => context.go(editorPath(lesson.lessonId)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: Space.x4),
                              Wrap(
                                spacing: Space.x3,
                                runSpacing: Space.x2,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  SegmentedControl<PracticeMode>(
                                    segments: PracticeMode.values,
                                    value: st.mode,
                                    labelBuilder: (m) => m.label,
                                    onChanged: st.busy ? null : ctl.setMode,
                                  ),
                                  Tooltip(
                                    message: 'Shape lines your take up word by word; Timing keeps real time (S)',
                                    child: SegmentedControl<StageView>(
                                      segments: StageView.values,
                                      value: st.view,
                                      labelBuilder: (v) => v == StageView.shape ? 'Shape view' : 'Timing view',
                                      onChanged: ctl.setView,
                                    ),
                                  ),
                                  _Legend(showTake: take != null && !st.concealed),
                                  if (st.loop != null)
                                    EchoButton(
                                      label: 'Clear loop',
                                      icon: LucideIcons.x,
                                      size: EchoButtonSize.small,
                                      variant: EchoButtonVariant.ghost,
                                      shortcut: 'Esc',
                                      onPressed: () => ctl.setLoop(null),
                                    ),
                                ],
                              ),
                              if (st.mode == PracticeMode.buildUp) ...[
                                const SizedBox(height: Space.x3),
                                Text(
                                  'Step ${st.buildStep + 1} of ${ctl.buildSteps().length}: ${ctl.wordsOf(ctl.unit).map((w) => w.text).join(' ')}',
                                  style: echo.text.bodySecondary,
                                ),
                              ],
                              const SizedBox(height: Space.x5),
                              if (st.phase == Phase.countdown)
                                Center(
                                  child: Text('${st.countdown}', style: echo.text.display.copyWith(color: p.learner)),
                                )
                              else
                                StudioStage(lesson: lesson, state: st, controller: ctl, take: take, playhead: _playhead),
                              const SizedBox(height: Space.x4),
                              Text(
                                'Click a word to hear it · drag across words to loop them · double-click to repeat a group · Ctrl + wheel to zoom',
                                style: echo.text.caption,
                              ),
                            ],
                          ),
                        ),
                        CoachPanel(state: st, controller: ctl, take: take),
                      ],
                    );
                  },
                ),
              ),
              TransportBar(
                state: st,
                controller: ctl,
                hasTake: take != null,
                level: _level,
                favorite: favorite,
                onFavorite: () => _toggleFavorite(favorite),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final _favoriteProvider = StreamProvider.autoDispose.family<bool, String>((ref, lessonId) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).watchSingleOrNull().map((l) => l?.favorite ?? false);
});

class _Legend extends StatelessWidget {
  const _Legend({required this.showTake});
  final bool showTake;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    Widget line(Color c, {bool dashed = false}) => SizedBox(
      width: 22,
      height: 3,
      child: Row(
        children: [
          for (var i = 0; i < (dashed ? 3 : 1); i++) ...[
            Expanded(child: Container(color: c)),
            if (dashed && i < 2) const SizedBox(width: 3),
          ],
        ],
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        line(p.reference),
        const SizedBox(width: Space.x1),
        Text('Original', style: echo.text.caption),
        if (showTake) ...[
          const SizedBox(width: Space.x3),
          line(p.learner, dashed: true),
          const SizedBox(width: Space.x1),
          Text('You', style: echo.text.caption),
        ],
      ],
    );
  }
}
