import 'dart:math' as math;

import 'package:drift/drift.dart' show Value, BooleanExpressionOperators;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../data/app_paths.dart';
import '../../data/database_provider.dart';
import '../../data/db/database.dart';
import '../../data/lessons/lesson_document.dart';
import '../../platform/worker/worker_client.dart';
import '../../platform/worker/worker_provider.dart';

/// Audio around a retyped sentence handed to the aligner, as in the pipeline.
const realignPadUs = 350000;

/// Re-times [text] over [startUs, endUs] of the lesson audio in [jobDir].
typedef Realign = Future<List<EditWord>> Function(String jobDir, int startUs, int endUs, String text);

/// The worker's `align.range`; overridable in tests.
final realignProvider = Provider<Realign>((ref) {
  return (jobDir, startUs, endUs, text) async {
    final worker = ref.read(workerClientProvider);
    if (worker == null) {
      throw const WorkerException('worker_unavailable', 'Echo\'s speech worker isn\'t installed.', 'Reinstall Echo to re-time edited sentences.');
    }
    final result = await worker.call('align.range', {'job_dir': jobDir, 'start': startUs / 1e6, 'end': endUs / 1e6, 'text': text});
    return [for (final w in (result['words'] as List).cast<Map<String, dynamic>>()) EditWord.fromWorker(w)];
  };
});

@immutable
class EditorState {
  const EditorState({
    required this.lessonId,
    required this.title,
    required this.revisionId,
    required this.doc,
    required this.saved,
    this.undo = const [],
    this.redo = const [],
    this.jobDir,
    this.saving = false,
    this.error,
  });

  final String lessonId;
  final String title;
  final String revisionId;
  final LessonDocument doc;

  /// The document as last loaded or saved; dirty when [doc] differs.
  final LessonDocument saved;
  final List<LessonDocument> undo;
  final List<LessonDocument> redo;

  /// The import's working folder, holding audio.wav (null if it is gone).
  final String? jobDir;
  final bool saving;
  final Object? error;

  bool get dirty => !identical(doc, saved);
  String? get audioPath => jobDir == null ? null : p.join(jobDir!, 'audio.wav');

  EditorState copyWith({
    String? revisionId,
    LessonDocument? doc,
    LessonDocument? saved,
    List<LessonDocument>? undo,
    List<LessonDocument>? redo,
    bool? saving,
    Object? error = _keep,
  }) =>
      EditorState(
        lessonId: lessonId,
        title: title,
        revisionId: revisionId ?? this.revisionId,
        doc: doc ?? this.doc,
        saved: saved ?? this.saved,
        undo: undo ?? this.undo,
        redo: redo ?? this.redo,
        jobDir: jobDir,
        saving: saving ?? this.saving,
        error: identical(error, _keep) ? this.error : error,
      );
}

const _keep = Object();

class EditorController extends AsyncNotifier<EditorState> {
  EditorController(this.lessonId);
  final String lessonId;

  static const historyLimit = 200;

  EchoDatabase get _db => ref.read(databaseProvider);

  @override
  Future<EditorState> build() async {
    final db = ref.watch(databaseProvider);
    final lesson = await (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).getSingleOrNull();
    if (lesson == null) throw StateError('This lesson no longer exists.');
    final revisionId = lesson.activeRevisionId;
    if (revisionId == null) throw StateError('This lesson is still being prepared.');
    final doc = await loadLessonDocument(db, revisionId);
    final job = await (db.select(db.jobs)
          ..where((j) => j.lessonId.equals(lessonId) & j.operation.equals('import'))
          ..limit(1))
        .getSingleOrNull();
    final dir = job == null ? null : ref.read(appPathsProvider).jobDir(job.id);
    return EditorState(
      lessonId: lessonId,
      title: lesson.title,
      revisionId: revisionId,
      doc: doc,
      saved: doc,
      jobDir: dir != null && dir.existsSync() ? dir.path : null,
    );
  }

  EditorState? get _s => state.value;

  /// Applies an edit; no-ops (the same document back) leave history alone.
  void apply(LessonDocument Function(LessonDocument) edit) {
    final s = _s;
    if (s == null || s.saving) return;
    final next = edit(s.doc);
    if (identical(next, s.doc)) return;
    final undo = [...s.undo, s.doc];
    state = AsyncData(s.copyWith(doc: next, undo: undo.length > historyLimit ? undo.sublist(undo.length - historyLimit) : undo, redo: const [], error: null));
  }

  bool get canUndo => (_s?.undo.isNotEmpty ?? false) && !(_s?.saving ?? true);
  bool get canRedo => (_s?.redo.isNotEmpty ?? false) && !(_s?.saving ?? true);

  void undo() {
    final s = _s;
    if (s == null || s.undo.isEmpty || s.saving) return;
    state = AsyncData(s.copyWith(doc: s.undo.last, undo: s.undo.sublist(0, s.undo.length - 1), redo: [...s.redo, s.doc]));
  }

  void redo() {
    final s = _s;
    if (s == null || s.redo.isEmpty || s.saving) return;
    state = AsyncData(s.copyWith(doc: s.redo.last, redo: s.redo.sublist(0, s.redo.length - 1), undo: [...s.undo, s.doc]));
  }

  /// Re-times retyped sentences (only those), then writes a new revision.
  Future<bool> save() async {
    final s = _s;
    if (s == null || s.saving || !s.dirty) return false;
    state = AsyncData(s.copyWith(saving: true, error: null));
    try {
      var doc = s.doc;
      final realign = ref.read(realignProvider);
      for (var i = 0; i < doc.sentences.length; i++) {
        final sent = doc.sentences[i];
        if (sent.pendingText == null) continue;
        if (s.jobDir == null) {
          throw const WorkerException('decode_failed', 'This lesson\'s working audio is missing.', 'Import the file again to re-time edited sentences.');
        }
        final lo = math.max(i > 0 ? doc.sentences[i - 1].endUs : 0, sent.startUs - realignPadUs);
        final hi = i + 1 < doc.sentences.length ? math.min(doc.sentences[i + 1].startUs, sent.endUs + realignPadUs) : sent.endUs + realignPadUs;
        final words = await realign(s.jobDir!, lo, hi, sent.pendingText!);
        doc = doc.withRealigned(i, words);
      }
      final revisionId = await saveLessonDocument(_db, lessonId: lessonId, baseRevisionId: s.revisionId, doc: doc);
      await (_db.update(_db.lessons)..where((l) => l.id.equals(lessonId))).write(LessonsCompanion(lastOpenedAt: Value(DateTime.now().toUtc())));
      // History stays usable across saves; the saved document is the new baseline.
      state = AsyncData(s.copyWith(revisionId: revisionId, doc: doc, saved: doc, saving: false, undo: identical(doc, s.doc) ? s.undo : [...s.undo, s.doc]));
      return true;
    } catch (e) {
      final now = _s ?? s;
      state = AsyncData(now.copyWith(saving: false, error: e));
      return false;
    }
  }

  /// Switches to an older revision (after the page confirmed discarding edits).
  Future<void> restore(String revisionId) async {
    await restoreRevision(_db, lessonId, revisionId);
    ref.invalidateSelf();
    await future;
  }

  void clearError() {
    final s = _s;
    if (s != null && s.error != null) state = AsyncData(s.copyWith(error: null));
  }
}

final editorProvider = AsyncNotifierProvider.autoDispose.family<EditorController, EditorState, String>(EditorController.new);
