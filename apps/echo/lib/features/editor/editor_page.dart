import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../studio/studio_page.dart' show studioPath;
import '../../app/destinations.dart';
import '../../data/database_provider.dart';
import '../../data/lessons/lesson_document.dart';
import '../../design/components/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../platform/lesson_player.dart';
import '../../platform/worker/worker_client.dart';
import 'editor_controller.dart';
import 'waveform.dart';
import 'waveform_editor.dart';

/// Seconds of audio either side of a cut when previewing it.
const previewCutUs = 1200000;

const _speakerTones = [Tone.reference, Tone.learner, Tone.success, Tone.caution, Tone.neutral, Tone.record];

String formatClock(int us) {
  final t = us / 1e6;
  final m = t ~/ 60;
  final s = t - m * 60;
  return '$m:${s.toStringAsFixed(1).padLeft(4, '0')}';
}

/// Editor (spec §3.5): fix what the recogniser heard, where thought groups
/// break and who is speaking. Saving makes a new revision; only retyped
/// sentences are re-timed.
class EditorPage extends ConsumerStatefulWidget {
  const EditorPage({super.key, required this.lessonId});
  final String lessonId;

  @override
  ConsumerState<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends ConsumerState<EditorPage> with SingleTickerProviderStateMixin {
  int _s = 0;
  (int, int)? _word;
  int? _cutUs;
  int? _playheadUs;
  Ticker? _ticker; // created on first play
  LessonPlayer? _playerRef;
  final _focus = FocusNode(debugLabel: 'editor');
  final _list = ScrollController();

  EditorController get _ctl => ref.read(editorProvider(widget.lessonId).notifier);
  LessonPlayer? get _player => _playerRef;

  @override
  void initState() {
    super.initState();
    // Captured now: dispose() must not touch providers.
    _playerRef = ref.read(lessonPlayerProvider);
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _playerRef?.stop();
    _focus.dispose();
    _list.dispose();
    super.dispose();
  }

  void _tick() {
    final pl = _player;
    final pos = pl?.positionUs;
    if (pos == null || !(pl?.isPlaying ?? false)) {
      _ticker?.stop();
      setState(() => _playheadUs = null);
      return;
    }
    setState(() => _playheadUs = pos);
  }

  Future<void> _play(int startUs, int endUs) async {
    final st = ref.read(editorProvider(widget.lessonId)).value;
    final pl = _player;
    if (st?.audioPath == null || pl == null) {
      EchoToast.show(context, 'Playback isn\'t available for this lesson.', icon: LucideIcons.volumeX, tone: Tone.caution);
      return;
    }
    try {
      await pl.load(st!.audioPath!);
      if (!mounted) return;
      pl.play(math.max(0, startUs), endUs);
      final t = _ticker ??= createTicker((_) => _tick());
      if (!t.isActive) t.start();
    } catch (e) {
      EchoToast.show(context, 'Couldn\'t play: $e', icon: LucideIcons.volumeX, tone: Tone.record);
    }
  }

  void _togglePlay(LessonDocument doc) {
    if (_player?.isPlaying ?? false) {
      _player!.stop();
      return;
    }
    final s = doc.sentences[_s];
    _play(s.startUs, s.endUs);
  }

  void _select(int s, [(int, int)? word]) {
    setState(() {
      _s = s;
      _word = word;
    });
  }

  /// Keeps the selection valid after the document changed shape.
  void _edit(LessonDocument Function(LessonDocument) edit, {int? cutUs, int? select, (int, int)? word}) {
    _ctl.apply(edit);
    final doc = ref.read(editorProvider(widget.lessonId)).value?.doc;
    if (doc == null) return;
    setState(() {
      _s = (select ?? _s).clamp(0, doc.sentences.length - 1);
      final sent = doc.sentences[_s];
      final w = word ?? _word;
      _word = w != null && w.$1 < sent.groups.length && w.$2 < sent.groups[w.$1].length ? w : null;
      if (cutUs != null) _cutUs = cutUs;
    });
  }

  // ------------------------------------------------------------ actions

  void _splitGroup(LessonDocument doc) {
    final w = _word;
    if (w == null) return;
    final sent = doc.sentences[_s];
    if (w.$2 == 0) return;
    final word = sent.groups[w.$1][w.$2];
    _edit((d) => d.splitGroup(_s, w.$1, w.$2), cutUs: word.startUs, word: (w.$1 + 1, 0));
  }

  void _mergeNext(LessonDocument doc) {
    final g = _word?.$1 ?? 0;
    final sent = doc.sentences[_s];
    final cut = g + 1 < sent.groups.length ? sent.groups[g + 1].first.startUs : sent.endUs;
    _edit((d) => d.mergeWithNext(_s, g), cutUs: cut);
  }

  void _newSentenceHere(LessonDocument doc) {
    final w = _word;
    if (w == null) return;
    if (w.$1 == 0 && w.$2 == 0) return;
    final cut = doc.sentences[_s].groups[w.$1][w.$2].startUs;
    _edit(
      (d) {
        final split = w.$2 > 0 ? d.splitGroup(_s, w.$1, w.$2) : d;
        return split.splitSentence(_s, w.$2 > 0 ? w.$1 + 1 : w.$1);
      },
      cutUs: cut,
      select: _s + 1,
      word: (0, 0),
    );
  }

  void _removeWord() {
    final w = _word;
    if (w == null) return;
    _edit((d) => d.removeWord(_s, w.$1, w.$2));
  }

  void _markChecked(LessonDocument doc) {
    final w = _word;
    if (w == null || !doc.sentences[_s].groups[w.$1][w.$2].uncertain) return;
    _edit((d) => d.markChecked(_s, w.$1, w.$2));
  }

  void _previewCut(LessonDocument doc) {
    final cut = _cutUs ?? (_word == null ? null : doc.sentences[_s].groups[_word!.$1][_word!.$2].startUs);
    if (cut == null) {
      EchoToast.show(context, 'Move or make a boundary first, then preview it.', icon: LucideIcons.scissors);
      return;
    }
    _play(cut - previewCutUs, cut + previewCutUs);
  }

  Future<void> _retype(LessonDocument doc, int s) async {
    final text = await showTextPrompt(context, title: 'What is said in sentence ${s + 1}?', initial: doc.sentences[s].text, action: 'Use this text');
    if (text == null) return;
    _edit((d) => d.retype(s, text), select: s);
    _focus.requestFocus();
  }

  Future<void> _renameSpeaker(LessonDocument doc, String id) async {
    final label = await showTextPrompt(context, title: 'Rename speaker', initial: doc.speakerLabels[id] ?? 'Speaker', action: 'Rename');
    if (label == null || label.trim().isEmpty) return;
    _edit((d) => d.renameSpeaker(id, label.trim()));
    _focus.requestFocus();
  }

  Future<void> _save() async {
    final st = ref.read(editorProvider(widget.lessonId)).value;
    if (st == null || !st.dirty) return;
    final retimed = st.doc.sentences.where((s) => s.pendingText != null).length;
    _player?.stop();
    final ok = await _ctl.save();
    if (!mounted || !ok) return;
    EchoToast.show(context, retimed == 0 ? 'Saved as a new version' : 'Saved; re-timed $retimed ${retimed == 1 ? 'sentence' : 'sentences'}', icon: LucideIcons.check, tone: Tone.success);
  }

  Future<void> _history(EditorState st) async {
    final picked = await showRevisionHistory(context, ref, widget.lessonId);
    if (picked == null || picked == st.revisionId || !mounted) return;
    if (st.dirty) {
      final ok = await showConfirm(context, title: 'Discard unsaved edits?', message: 'Restoring an older version replaces what you changed since the last save.', action: 'Discard and restore');
      if (ok != true) return;
    }
    _player?.stop();
    await _ctl.restore(picked);
    if (mounted) {
      setState(() {
        _s = 0;
        _word = null;
        _cutUs = null;
      });
    }
  }

  /// Leaving is guarded by [confirmLeaveEditor] on the route.
  void _back(EditorState? st) => context.go(Destination.library.path);

  /// Saves pending edits (practice uses the saved lesson), then opens the
  /// Studio. Unchecked words don't block practice.
  Future<void> _practice() async {
    final st = ref.read(editorProvider(widget.lessonId)).value;
    if (st == null || st.saving) return;
    if (st.dirty) {
      await _save();
      if (!mounted || (ref.read(editorProvider(widget.lessonId)).value?.dirty ?? true)) return;
    }
    if (mounted) context.go(studioPath(widget.lessonId));
  }

  // ------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final async = ref.watch(editorProvider(widget.lessonId));
    ref.listen(editorProvider(widget.lessonId).select((a) => a.value?.error), (_, err) {
      if (err == null) return;
      final (msg, hint) = err is WorkerException ? (err.message, err.hint) : ('$err', null);
      EchoToast.show(context, hint == null ? msg : '$msg $hint', icon: LucideIcons.circleAlert, tone: Tone.record, duration: const Duration(seconds: 6));
      _ctl.clearError();
    });

    final st = async.value;
    return PageScaffold(
      overline: 'Editor',
      title: st?.title ?? 'Lesson',
      maxContentWidth: 1400,
      actions: [
        EchoIconButton(icon: LucideIcons.arrowLeft, tooltip: 'Back to Library', onPressed: () => _back(st)),
        EchoIconButton(icon: LucideIcons.undo2, tooltip: 'Undo (Ctrl Z)', onPressed: st != null && _ctl.canUndo ? _ctl.undo : null),
        EchoIconButton(icon: LucideIcons.redo2, tooltip: 'Redo (Ctrl Y)', onPressed: st != null && _ctl.canRedo ? _ctl.redo : null),
        EchoButton(label: 'History', icon: LucideIcons.history, onPressed: st == null || st.saving ? null : () => _history(st)),
        EchoButton(
          label: st?.saving == true ? 'Saving…' : 'Save',
          icon: LucideIcons.save,
          variant: EchoButtonVariant.secondary,
          shortcut: 'Ctrl S',
          onPressed: st != null && st.dirty && !st.saving ? _save : null,
        ),
        EchoButton(label: 'Practice', icon: LucideIcons.mic, variant: EchoButtonVariant.primary, onPressed: st != null && !st.saving && st.doc.sentences.isNotEmpty ? _practice : null),
      ],
      child: async.when(
        loading: () => const Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))),
        error: (e, _) => EmptyState(
          icon: LucideIcons.fileX,
          title: 'This lesson can\'t be edited',
          message: e is StateError ? e.message : '$e',
          actions: [EchoButton(label: 'Back to Library', onPressed: () => context.go(Destination.library.path))],
        ),
        data: (st) => _body(context, st, echo),
      ),
    );
  }

  Widget _body(BuildContext context, EditorState st, EchoTheme echo) {
    final p = echo.palette;
    final doc = st.doc;
    if (_s >= doc.sentences.length) _s = doc.sentences.length - 1;
    final waveform = st.audioPath == null ? null : ref.watch(waveformProvider(st.audioPath!)).value;
    final sent = doc.sentences[_s];
    final selWord = _word == null ? null : sent.groups[_word!.$1][_word!.$2];

    final bindings = <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.keyZ, control: true): _ctl.undo,
      const SingleActivator(LogicalKeyboardKey.keyY, control: true): _ctl.redo,
      const SingleActivator(LogicalKeyboardKey.keyZ, control: true, shift: true): _ctl.redo,
      const SingleActivator(LogicalKeyboardKey.keyS, control: true): _save,
      const SingleActivator(LogicalKeyboardKey.space): () => _togglePlay(doc),
      const SingleActivator(LogicalKeyboardKey.keyS): () => _splitGroup(doc),
      const SingleActivator(LogicalKeyboardKey.keyM): () => _mergeNext(doc),
      const SingleActivator(LogicalKeyboardKey.enter): () => _newSentenceHere(doc),
      const SingleActivator(LogicalKeyboardKey.keyP): () => _previewCut(doc),
      const SingleActivator(LogicalKeyboardKey.keyC): () => _markChecked(doc),
      const SingleActivator(LogicalKeyboardKey.keyE): () => _retype(doc, _s),
      const SingleActivator(LogicalKeyboardKey.f2): () => _retype(doc, _s),
      const SingleActivator(LogicalKeyboardKey.delete): _removeWord,
      const SingleActivator(LogicalKeyboardKey.arrowDown): () => _select(math.min(doc.sentences.length - 1, _s + 1)),
      const SingleActivator(LogicalKeyboardKey.arrowUp): () => _select(math.max(0, _s - 1)),
      const SingleActivator(LogicalKeyboardKey.arrowRight): () => _stepWord(doc, 1),
      const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _stepWord(doc, -1),
    };

    return CallbackShortcuts(
      bindings: bindings,
      child: Focus(
        focusNode: _focus,
        autofocus: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Overview(doc: doc, selected: _s, durationUs: waveform?.durationUs, playheadUs: _playheadUs, onSelect: (s) => _select(s)),
            const SizedBox(height: Space.x2),
            Container(
              height: 186,
              decoration: BoxDecoration(
                color: p.surface1,
                borderRadius: Radii.card,
                border: Border.all(color: p.lineSubtle),
              ),
              clipBehavior: Clip.antiAlias,
              child: WaveformEditor(
                doc: doc,
                sentence: _s,
                waveform: waveform,
                selectedWord: _word,
                playheadUs: _playheadUs,
                cutUs: _cutUs,
                onMoveBoundary: (g, count) {
                  final both = [...sent.groups[g], ...sent.groups[g + 1]];
                  _edit((d) => d.moveBoundary(_s, g, count), cutUs: both[count].startUs);
                },
                onTrim: (start, t) => _edit((d) => start ? d.trimStart(_s, t) : d.trimEnd(_s, t, mediaEndUs: waveform?.durationUs), cutUs: t),
                onSelectWord: (g, w) {
                  _select(_s, (g, w));
                  _focus.requestFocus();
                },
                onPlay: _play,
              ),
            ),
            const SizedBox(height: Space.x3),
            _Toolbar(
              doc: doc,
              selected: selWord,
              canSplit: _word != null && _word!.$2 > 0,
              canNewSentence: _word != null && (_word!.$1 > 0 || _word!.$2 > 0) && sent.pendingText == null,
              playing: _playheadUs != null,
              onPlay: () => _togglePlay(doc),
              onSplit: () => _splitGroup(doc),
              onMerge: () => _mergeNext(doc),
              onNewSentence: () => _newSentenceHere(doc),
              onPreview: () => _previewCut(doc),
              onChecked: () => _markChecked(doc),
              onAllChecked: () => _edit((d) => d.markAllChecked()),
              onRemove: _removeWord,
            ),
            const SizedBox(height: Space.x3),
            Expanded(
              child: ListView.builder(
                controller: _list,
                itemCount: doc.sentences.length,
                itemBuilder: (context, i) => _SentenceRow(
                  key: ValueKey(i),
                  index: i,
                  doc: doc,
                  selected: i == _s,
                  selectedWord: i == _s ? _word : null,
                  onSelect: (w) {
                    _select(i, w);
                    _focus.requestFocus();
                  },
                  onPlay: () {
                    _select(i);
                    _play(doc.sentences[i].startUs, doc.sentences[i].endUs);
                  },
                  onRetype: () => _retype(doc, i),
                  onJoinNext: i + 1 < doc.sentences.length ? () => _edit((d) => d.joinSentences(i), select: i, cutUs: doc.sentences[i + 1].startUs) : null,
                  onDelete: doc.sentences.length > 1 ? () => _edit((d) => d.removeSentence(i), select: math.max(0, i - 1)) : null,
                  onSpeaker: (id) => _edit((d) => d.setSpeaker(i, id)),
                  onRenameSpeaker: (id) => _renameSpeaker(doc, id),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _stepWord(LessonDocument doc, int dir) {
    final words = <(int, int)>[];
    final sent = doc.sentences[_s];
    for (var g = 0; g < sent.groups.length; g++) {
      for (var w = 0; w < sent.groups[g].length; w++) {
        words.add((g, w));
      }
    }
    final at = _word == null ? (dir > 0 ? -1 : words.length) : words.indexOf(_word!);
    final next = at + dir;
    if (next < 0 || next >= words.length) return;
    _select(_s, words[next]);
  }
}

/// The whole lesson as a strip of sentence blocks; click to jump.
class _Overview extends StatelessWidget {
  const _Overview({required this.doc, required this.selected, required this.onSelect, this.durationUs, this.playheadUs});
  final LessonDocument doc;
  final int selected;
  final int? durationUs;
  final int? playheadUs;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.echo.palette;
    final total = math.max(durationUs ?? 0, doc.sentences.last.endUs);
    final speakers = doc.speakerLabels.keys.toList();
    return SizedBox(
      height: 22,
      child: LayoutBuilder(
        builder: (context, c) {
          double x(int us) => us / math.max(1, total) * c.maxWidth;
          return Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(color: p.surface1, borderRadius: Radii.input),
                ),
              ),
              for (final (i, s) in doc.sentences.indexed)
                Positioned(
                  left: x(s.startUs),
                  width: math.max(3, x(s.endUs) - x(s.startUs) - 1),
                  top: i == selected ? 0 : 4,
                  bottom: i == selected ? 0 : 4,
                  child: Tooltip(
                    message: '${i + 1}. ${s.text}',
                    waitDuration: const Duration(milliseconds: 400),
                    child: GestureDetector(
                      onTap: () => onSelect(i),
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: (_speakerTones[math.max(0, speakers.indexOf(s.speakerId ?? '')) % _speakerTones.length].colors(context).$1).withValues(
                              alpha: i == selected ? 1 : (s.uncertain || s.pendingText != null ? 0.75 : 0.4),
                            ),
                            borderRadius: const BorderRadius.all(Radius.circular(2)),
                            border: s.uncertain ? Border.all(color: p.caution, width: 1.5) : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (playheadUs != null)
                Positioned(
                  left: x(playheadUs!),
                  top: 0,
                  bottom: 0,
                  child: Container(width: 1.5, color: p.textPrimary),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.doc,
    required this.selected,
    required this.canSplit,
    required this.canNewSentence,
    required this.playing,
    required this.onPlay,
    required this.onSplit,
    required this.onMerge,
    required this.onNewSentence,
    required this.onPreview,
    required this.onChecked,
    required this.onAllChecked,
    required this.onRemove,
  });

  final LessonDocument doc;
  final EditWord? selected;
  final bool canSplit, canNewSentence, playing;
  final VoidCallback onPlay, onSplit, onMerge, onNewSentence, onPreview, onChecked, onAllChecked, onRemove;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final flagged = doc.uncertainCount;
    return Wrap(
      spacing: Space.x2,
      runSpacing: Space.x2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        EchoButton(label: playing ? 'Stop' : 'Play sentence', icon: playing ? LucideIcons.square : LucideIcons.play, size: EchoButtonSize.small, shortcut: 'Space', onPressed: onPlay),
        EchoButton(label: 'Split group', icon: LucideIcons.scissors, size: EchoButtonSize.small, shortcut: 'S', onPressed: canSplit ? onSplit : null),
        EchoButton(label: 'Merge with next', icon: LucideIcons.combine, size: EchoButtonSize.small, shortcut: 'M', onPressed: onMerge),
        EchoButton(label: 'New sentence here', icon: LucideIcons.cornerDownLeft, size: EchoButtonSize.small, shortcut: 'Enter', onPressed: canNewSentence ? onNewSentence : null),
        EchoButton(label: 'Preview cut', icon: LucideIcons.headphones, size: EchoButtonSize.small, shortcut: 'P', onPressed: onPreview),
        if (selected != null) ...[
          EchoButton(label: 'Remove word', icon: LucideIcons.eraser, size: EchoButtonSize.small, variant: EchoButtonVariant.ghost, onPressed: onRemove),
          if (selected!.uncertain) EchoButton(label: 'Word is right', icon: LucideIcons.check, size: EchoButtonSize.small, shortcut: 'C', onPressed: onChecked),
        ],
        if (flagged > 0) ...[
          const SizedBox(width: Space.x2),
          Pill('$flagged to check', tone: Tone.caution, icon: LucideIcons.textSearch),
          EchoButton(label: 'All look right', size: EchoButtonSize.small, variant: EchoButtonVariant.ghost, onPressed: onAllChecked),
        ],
        if (selected != null)
          Text('“${selected!.text}”  ${formatClock(selected!.startUs)}–${formatClock(selected!.endUs)}${_why(selected!)}', style: echo.text.caption.copyWith(color: p.textSecondary)),
      ],
    );
  }

  static String _why(EditWord w) {
    if (!w.uncertain) return '';
    final reasons = <String>[
      if (w.detail['aligned'] == false) 'not found in the audio',
      if (w.detail['known'] == false) 'pronunciation guessed',
      if ((w.detail['asr'] as num?) != null && (w.detail['asr'] as num) < 0.5) 'recogniser unsure',
      if ((w.detail['align'] as num?) != null && (w.detail['align'] as num) < -4) 'weak match',
    ];
    return reasons.isEmpty ? '' : '  ·  ${reasons.join(', ')}';
  }
}

class _SentenceRow extends StatelessWidget {
  const _SentenceRow({
    super.key,
    required this.index,
    required this.doc,
    required this.selected,
    required this.selectedWord,
    required this.onSelect,
    required this.onPlay,
    required this.onRetype,
    required this.onJoinNext,
    required this.onDelete,
    required this.onSpeaker,
    required this.onRenameSpeaker,
  });

  final int index;
  final LessonDocument doc;
  final bool selected;
  final (int, int)? selectedWord;
  final void Function((int, int)? word) onSelect;
  final VoidCallback onPlay, onRetype;
  final VoidCallback? onJoinNext, onDelete;
  final ValueChanged<String> onSpeaker, onRenameSpeaker;

  @override
  Widget build(BuildContext context) {
    final echo = context.echo;
    final p = echo.palette;
    final s = doc.sentences[index];
    final speakers = doc.speakerLabels.keys.toList();
    final si = speakers.indexOf(s.speakerId ?? '');
    final tone = _speakerTones[math.max(0, si) % _speakerTones.length];
    final wordStyle = echo.text.body.copyWith(height: 1.5);

    final words = <Widget>[];
    if (s.pendingText != null) {
      words.add(Text(s.pendingText!, style: wordStyle.copyWith(fontStyle: FontStyle.italic)));
      words.add(const Pill('Re-times on save', tone: Tone.caution, icon: LucideIcons.clock));
    } else {
      for (var g = 0; g < s.groups.length; g++) {
        if (g > 0) {
          words.add(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Container(
                width: 2,
                height: 18,
                decoration: BoxDecoration(color: p.reference.withValues(alpha: 0.7), borderRadius: Radii.pill),
              ),
            ),
          );
        }
        for (var w = 0; w < s.groups[g].length; w++) {
          final word = s.groups[g][w];
          final isSel = selectedWord == (g, w);
          words.add(
            GestureDetector(
              onTap: () => onSelect((g, w)),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(color: isSel ? p.referenceSoft : null, borderRadius: const BorderRadius.all(Radius.circular(3))),
                  child: Text(
                    word.text,
                    style: wordStyle.copyWith(
                      decoration: word.uncertain ? TextDecoration.underline : null,
                      decorationColor: p.caution,
                      decorationStyle: TextDecorationStyle.wavy,
                      decorationThickness: 1.6,
                    ),
                  ),
                ),
              ),
            ),
          );
        }
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: Space.x1),
      child: Pressable(
        onPressed: () => onSelect(null),
        borderRadius: Radii.card,
        pressScale: 1,
        semanticLabel: 'Sentence ${index + 1}: ${s.text}',
        builder: (context, st) => AnimatedContainer(
          duration: echo.motion(Motion.fast),
          padding: const EdgeInsets.symmetric(horizontal: Space.x3, vertical: Space.x2),
          decoration: BoxDecoration(
            color: selected ? p.surface2 : (st.hovered ? p.surface1 : null),
            borderRadius: Radii.card,
            border: Border.all(color: selected ? p.lineStrong : Colors.transparent),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 64,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(formatClock(s.startUs), style: echo.text.mono.copyWith(color: p.textTertiary, fontSize: 12)),
                ),
              ),
              SizedBox(
                width: 128,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: _SpeakerChip(labels: doc.speakerLabels, current: s.speakerId, tone: tone, onPick: onSpeaker, onRename: onRenameSpeaker),
                ),
              ),
              Expanded(
                child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 2, runSpacing: 2, children: words),
              ),
              const SizedBox(width: Space.x2),
              Opacity(
                opacity: selected || st.hovered ? 1 : 0,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    EchoIconButton(icon: LucideIcons.play, tooltip: 'Play', size: 28, iconSize: 15, onPressed: onPlay),
                    EchoIconButton(icon: LucideIcons.pencilLine, tooltip: 'Fix the words (E)', size: 28, iconSize: 15, onPressed: onRetype),
                    EchoIconButton(icon: LucideIcons.arrowDownToLine, tooltip: 'Join with next sentence', size: 28, iconSize: 15, onPressed: onJoinNext),
                    EchoIconButton(icon: LucideIcons.trash2, tooltip: 'Delete sentence', size: 28, iconSize: 15, onPressed: onDelete),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpeakerChip extends StatelessWidget {
  const _SpeakerChip({required this.labels, required this.current, required this.tone, required this.onPick, required this.onRename});
  final Map<String, String> labels;
  final String? current;
  final Tone tone;
  final ValueChanged<String> onPick, onRename;

  @override
  Widget build(BuildContext context) {
    final p = context.echo.palette;
    final label = labels[current] ?? 'Speaker';
    if (labels.length <= 1 && current != null) {
      return Tooltip(
        message: '$label · Rename speaker',
        child: GestureDetector(
          onTap: () => onRename(current!),
          child: Pill(label, tone: tone, dot: true),
        ),
      );
    }
    return MenuAnchor(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(p.surface2),
        side: WidgetStatePropertyAll(BorderSide(color: p.lineStrong)),
      ),
      menuChildren: [
        for (final e in labels.entries)
          MenuItemButton(
            leadingIcon: Icon(e.key == current ? LucideIcons.check : LucideIcons.user, size: 15, color: p.textSecondary),
            onPressed: () => onPick(e.key),
            child: Text(e.value, style: context.echo.text.body),
          ),
        if (current != null)
          MenuItemButton(
            leadingIcon: Icon(LucideIcons.pencilLine, size: 15, color: p.textSecondary),
            onPressed: () => onRename(current!),
            child: Text('Rename "$label"…', style: context.echo.text.body),
          ),
      ],
      builder: (context, controller, _) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Tooltip(
          message: label,
          child: GestureDetector(
            onTap: () => controller.isOpen ? controller.close() : controller.open(),
            child: Pill(label, tone: tone, dot: true),
          ),
        ),
      ),
    );
  }
}

/// The Editor route's exit guard: any way out (back, the rail, shortcuts)
/// asks before unsaved edits are dropped.
Future<bool> confirmLeaveEditor(BuildContext context, String lessonId) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final st = container.read(editorProvider(lessonId)).value;
  if (st == null || !st.dirty) return true;
  final ok = await showConfirm(context, title: 'Leave without saving?', message: 'Your edits since the last save will be lost.', action: 'Leave');
  return ok == true;
}

/// Version history: every save is kept. Returns the revision to restore.
Future<String?> showRevisionHistory(BuildContext context, WidgetRef ref, String lessonId) {
  final echo = context.echo;
  final db = ref.read(databaseProvider);
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close history',
    barrierColor: echo.palette.scrim,
    transitionDuration: echo.motion(Motion.medium),
    pageBuilder: (ctx, _, _) => Align(
      alignment: Alignment.centerRight,
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          width: 360,
          margin: const EdgeInsets.all(Space.x3),
          padding: const EdgeInsets.all(Space.x5),
          decoration: BoxDecoration(
            color: echo.palette.bgRaised,
            borderRadius: Radii.dialog,
            border: Border.all(color: echo.palette.lineStrong),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Version history', style: echo.text.heading)),
                  EchoIconButton(icon: LucideIcons.x, tooltip: 'Close', onPressed: () => Navigator.of(ctx).pop()),
                ],
              ),
              const SizedBox(height: Space.x1),
              Text('Every save is kept. Restoring makes an older version current; nothing is deleted.', style: echo.text.caption.copyWith(color: echo.palette.textSecondary)),
              const SizedBox(height: Space.x4),
              Expanded(
                child: FutureBuilder(
                  future: listRevisions(db, lessonId),
                  builder: (ctx, snap) {
                    final list = snap.data;
                    if (list == null) return const SizedBox.shrink();
                    return ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: Space.x2),
                      itemBuilder: (ctx, i) {
                        final r = list[i];
                        final when = MaterialLocalizations.of(ctx).formatMediumDate(r.createdAt.toLocal());
                        final time = TimeOfDay.fromDateTime(r.createdAt.toLocal()).format(ctx);
                        return Panel(
                          padding: const EdgeInsets.all(Space.x3),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(r.edited ? 'Edited' : 'Imported', style: echo.text.label),
                                    Text('$when, $time · ${r.sentences} sentences', style: echo.text.caption.copyWith(color: echo.palette.textSecondary)),
                                  ],
                                ),
                              ),
                              if (r.active) const Pill('Current', tone: Tone.success) else EchoButton(label: 'Restore', size: EchoButtonSize.small, onPressed: () => Navigator.of(ctx).pop(r.id)),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    transitionBuilder: (ctx, anim, _, child) => SlideTransition(
      position: Tween(begin: const Offset(0.06, 0), end: Offset.zero).animate(CurvedAnimation(parent: anim, curve: Motion.standard)),
      child: FadeTransition(opacity: anim, child: child),
    ),
  );
}
