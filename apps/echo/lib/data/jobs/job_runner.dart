import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:echo_native/echo_native.dart' show FeatureFile;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../platform/worker/worker_client.dart';
import '../../platform/worker/worker_provider.dart';
import '../app_paths.dart';
import '../database_provider.dart';
import '../db/database.dart';
import '../lessons/conversation.dart';
import '../lessons/idiom_set.dart';
import '../lessons/lesson_script.dart';
import '../lessons/lesson_import.dart';
import '../media_store.dart';

/// The steps of a lesson import, in order. Worker steps run in the Python
/// worker; the others run here. Only a script lesson is synthesized; a
/// recording starts at [copy].
enum ImportStep {
  synthesize('synthesizing', 0.30, 'Voicing the lines'),
  copy('decoding', 0.03, 'Copying the file'),
  prepare('decoding', 0.05, 'Reading the audio'),
  transcribe('transcribing', 0.50, 'Transcribing'),
  align('aligning', 0.22, 'Timing every word'),
  speakers('segmenting', 0.07, 'Telling speakers apart'),
  segment('segmenting', 0.03, 'Finding thought groups'),
  features('analyzing', 0.07, 'Mapping the melody'),
  save('analyzing', 0.03, 'Saving');

  const ImportStep(this.jobStage, this.weight, this.label);

  /// Value for Jobs.stage while this step runs.
  final String jobStage;
  final double weight;
  final String label;

  bool get inWorker => const {synthesize, prepare, transcribe, align, speakers, segment}.contains(this);
}

/// The steps a job runs: a script is voiced, then handled like a recording
/// whose words are already known (so transcribing it is instant).
List<ImportStep> _stepsOf(Map<String, dynamic> checkpoint) =>
    checkpoint['script'] != null ? ImportStep.values : [for (final s in ImportStep.values) if (s != ImportStep.synthesize) s];

/// Share of a job's work [step] stands for.
double _weightOf(ImportStep step, List<ImportStep> steps) {
  final script = steps.contains(ImportStep.synthesize);
  double w(ImportStep s) => script && s == ImportStep.transcribe ? 0.01 : s.weight;
  return w(step) / steps.fold<double>(0, (sum, s) => sum + w(s));
}

const pipelineVersion = 'd3.1';
const importOperation = 'import';

/// A lesson already imported from [source] (the same file path), newest
/// first; null if none.
Future<({String id, String title, bool needsReview})?> lessonFromSource(EchoDatabase db, String source) async {
  final row = await db.customSelect(
    "SELECT l.id, l.title, l.status FROM jobs j JOIN lessons l ON l.id = j.lesson_id "
    "WHERE j.operation = 'import' AND l.status IN ('ready', 'needs_review', 'preparing') "
    "AND lower(json_extract(j.checkpoint_json, '\$.source')) = lower(?) "
    'ORDER BY l.created_at DESC, j.rowid DESC LIMIT 1',
    variables: [Variable.withString(source)],
    readsFrom: {db.jobs, db.lessons},
  ).getSingleOrNull();
  if (row == null) return null;
  return (id: row.read<String>('id'), title: row.read<String>('title'), needsReview: row.read<String>('status') != 'ready');
}

/// Files whose picture Echo leaves out, keeping only the sound.
const videoExtensions = {'mp4', 'm4v', 'mov', 'mkv', 'webm', 'avi'};

/// Live view of one job for the UI.
@immutable
class JobView {
  const JobView({
    required this.jobId,
    required this.lessonId,
    required this.step,
    required this.progress,
    this.error,
    this.state = JobState.running,
  });

  final String jobId;
  final String? lessonId;
  final ImportStep? step;
  final double progress;
  final WorkerException? error;
  final JobState state;

  String get label => switch (state) {
        JobState.queued => 'Waiting',
        JobState.running => step?.label ?? 'Starting',
        JobState.failed => error?.message ?? 'Failed',
        JobState.done => 'Ready',
      };
}

enum JobState { queued, running, failed, done }

/// Turns the step-level checkpoint into the JSON kept in Jobs.checkpointJson.
class _Checkpoint {
  _Checkpoint(this.data);
  factory _Checkpoint.parse(String? json) => _Checkpoint(json == null ? {} : (jsonDecode(json) as Map).cast<String, dynamic>());
  final Map<String, dynamic> data;

  Set<String> get done => {...(data['done'] as List? ?? const []).cast<String>()};
  void markDone(ImportStep step) => data['done'] = [...done, step.name];
  String encode() => jsonEncode(data);
}

typedef FeatureAnalyzer = Future<int> Function(String input, String output);

/// Runs lesson imports one at a time and survives restarts: every finished
/// step is recorded in the Jobs row, and [resumeAll] continues unfinished
/// jobs from the first step not yet done (worker steps are idempotent, and
/// transcription itself resumes mid-file).
class JobRunner extends Notifier<Map<String, JobView>> {
  JobRunner({this.analyzeFeatures = FeatureFile.analyze});

  final FeatureAnalyzer analyzeFeatures;

  EchoDatabase get _db => ref.read(databaseProvider);
  AppPaths get _paths => ref.read(appPathsProvider);

  final _queue = <String>[];
  String? _running;
  WorkerCall? _call;
  final _cancelRequested = <String>{};
  bool _resumed = false;
  bool _disposed = false;

  @override
  Map<String, JobView> build() {
    ref.onDispose(() {
      // App shutting down: leave the job where it is; resumeAll picks it up next time.
      _disposed = true;
      _call?.cancel();
    });
    return const {};
  }

  /// Creates a lesson and an import job for [source]; returns the lesson id.
  Future<String> startImport(String source, {String? title, String sourceType = 'audio'}) async {
    final now = DateTime.now().toUtc();
    final lessonId = const Uuid().v4();
    final jobId = const Uuid().v4();
    final name = title ?? _titleFrom(source);
    await _db.transaction(() async {
      await _db.into(_db.lessons).insert(LessonsCompanion.insert(
            id: lessonId,
            title: name,
            sourceType: sourceType,
            createdAt: now,
          ));
      await _db.into(_db.jobs).insert(JobsCompanion.insert(
            id: jobId,
            operation: importOperation,
            inputHash: '',
            pipelineVersion: pipelineVersion,
            stage: 'queued',
            checkpointJson: Value(_Checkpoint({'source': source, 'title': name, 'done': <String>[]}).encode()),
            lessonId: Value(lessonId),
            updatedAt: now,
          ));
    });
    _enqueue(jobId, lessonId);
    return lessonId;
  }

  /// Creates a lesson that [script] (idioms or a conversation) is spoken
  /// into, and its job; returns the lesson id. The worker voices it, then it
  /// is timed like a recording.
  Future<String> startScript(LessonScript script) async {
    final tidy = script.tidy();
    final now = DateTime.now().toUtc();
    final lessonId = const Uuid().v4();
    final jobId = const Uuid().v4();
    final name = tidy.title.isNotEmpty ? tidy.title : _scriptTitle(tidy);
    await _db.transaction(() async {
      await _db.into(_db.lessons).insert(LessonsCompanion.insert(
            id: lessonId,
            title: name,
            sourceType: 'script',
            tagsJson: Value(jsonEncode([tidy.tag])),
            createdAt: now,
          ));
      await _db.into(_db.jobs).insert(JobsCompanion.insert(
            id: jobId,
            operation: importOperation,
            inputHash: '',
            pipelineVersion: pipelineVersion,
            stage: 'queued',
            checkpointJson: Value(_Checkpoint({'script': tidy.toJson(), 'title': name, 'done': <String>[]}).encode()),
            lessonId: Value(lessonId),
            updatedAt: now,
          ));
    });
    _enqueue(jobId, lessonId);
    return lessonId;
  }

  /// A title for a script that has none.
  static String _scriptTitle(LessonScript s) => switch (s) {
        IdiomSet(:final idioms) => 'Idioms: ${idioms.map((i) => i.phrase).take(2).join(', ')}',
        Conversation(:final idioms, :final turns) => idioms.isNotEmpty
            ? 'Conversation: ${idioms.map((i) => i.phrase).take(2).join(', ')}'
            : 'Conversation: ${turns.first.text.split(' ').take(5).join(' ')}…',
        _ => 'New lesson',
      };

  /// Replaces the script of script lesson [lessonId] with [script] and voices
  /// it again, in the same job (so the lesson's audio stays where every
  /// reader looks for it). Earlier revisions, and the practice on them, are
  /// kept; the new one becomes current. Returns [lessonId].
  Future<String> revoice(String lessonId, LessonScript script) async {
    final tidy = script.tidy();
    final job = await (_db.select(_db.jobs)
          ..where((j) => j.lessonId.equals(lessonId) & j.operation.equals(importOperation))
          ..limit(1))
        .getSingleOrNull();
    if (job == null) throw StateError('This lesson has no voice job.');
    if (_running == job.id || _queue.contains(job.id)) {
      throw const WorkerException('busy', 'This lesson is still being voiced.', 'Wait until it is ready, then edit it again.');
    }
    final revisions = await (_db.select(_db.revisions)..where((r) => r.lessonId.equals(lessonId))).get();
    // Everything the worker made from the old script is made again.
    final dir = _paths.jobDir(job.id);
    for (final name in ['synth.wav', 'script.json', 'probe.json', 'audio.wav', 'transcript.json', 'transcript.partial.jsonl', 'aligned.json', 'speakers.json', 'lesson.json']) {
      final f = File(p.join(dir.path, name));
      if (await f.exists()) await f.delete();
    }
    final title = tidy.title.isEmpty ? null : tidy.title;
    await _db.transaction(() async {
      await (_db.update(_db.jobs)..where((j) => j.id.equals(job.id))).write(JobsCompanion(
        stage: const Value('queued'),
        progress: const Value(0),
        error: const Value(null),
        checkpointJson: Value(_Checkpoint({
          'script': tidy.toJson(),
          'title': ?title,
          'done': <String>[],
          'keepRevisions': [for (final r in revisions) r.id],
        }).encode()),
        updatedAt: Value(DateTime.now().toUtc()),
      ));
      await (_db.update(_db.lessons)..where((l) => l.id.equals(lessonId))).write(LessonsCompanion(
        status: const Value('preparing'),
        title: title == null ? const Value.absent() : Value(title),
        tagsJson: Value(jsonEncode([tidy.tag])),
      ));
    });
    _enqueue(job.id, lessonId);
    return lessonId;
  }

  /// The script a script lesson was voiced from, to edit it; null for a
  /// recording. Speed and voices come with it.
  Future<LessonScript?> scriptOf(String lessonId) => lessonScriptOf(_db, lessonId);

  /// Picks up every job that didn't finish (call once at startup).
  Future<void> resumeAll() async {
    if (_resumed) return;
    _resumed = true;
    final open = await (_db.select(_db.jobs)
          ..where((j) => j.operation.equals(importOperation) & j.stage.isNotIn(const ['ready', 'needs_review', 'failed', 'cancelled']))
          ..orderBy([(j) => OrderingTerm.asc(j.updatedAt)]))
        .get();
    for (final j in open) {
      _enqueue(j.id, j.lessonId);
    }
    // Failed jobs are shown, not retried automatically.
    final failed = await (_db.select(_db.jobs)
          ..where((j) => j.operation.equals(importOperation) & j.stage.equals('failed')))
        .get();
    for (final j in failed) {
      final err = j.error == null ? null : WorkerException.fromJson((jsonDecode(j.error!) as Map).cast<String, dynamic>());
      _set(JobView(jobId: j.id, lessonId: j.lessonId, step: null, progress: j.progress, error: err, state: JobState.failed));
    }
  }

  Future<void> retry(String jobId) async {
    final job = await (_db.select(_db.jobs)..where((j) => j.id.equals(jobId))).getSingleOrNull();
    if (job == null) return;
    await (_db.update(_db.jobs)..where((j) => j.id.equals(jobId))).write(JobsCompanion(
      stage: const Value('queued'),
      error: const Value(null),
      retryCount: Value(job.retryCount + 1),
      updatedAt: Value(DateTime.now().toUtc()),
    ));
    if (job.lessonId != null) {
      await (_db.update(_db.lessons)..where((l) => l.id.equals(job.lessonId!))).write(const LessonsCompanion(status: Value('preparing')));
    }
    _enqueue(jobId, job.lessonId);
  }

  /// Stops the job and removes its lesson.
  Future<void> cancel(String jobId) async {
    _cancelRequested.add(jobId);
    _queue.remove(jobId);
    if (_running == jobId) {
      _call?.cancel();
      return; // _run finishes the cleanup
    }
    await _discard(jobId);
  }

  /// Deletes a lesson with its segments, speakers and working files. A
  /// running import is cancelled first. Stored media stays: it is
  /// content-addressed and may back another lesson.
  Future<void> deleteLesson(String lessonId) async {
    final jobs = await (_db.select(_db.jobs)..where((j) => j.lessonId.equals(lessonId))).get();
    for (final j in jobs) {
      if (_running == j.id || _queue.contains(j.id)) {
        await cancel(j.id); // removes the lesson when the step stops
      } else {
        final dir = _paths.jobDir(j.id);
        if (await dir.exists()) await dir.delete(recursive: true);
        await (_db.delete(_db.jobs)..where((x) => x.id.equals(j.id))).go();
        if (!_disposed) state = {...state}..remove(j.id);
      }
    }
    await (_db.delete(_db.lessons)..where((l) => l.id.equals(lessonId))).go();
  }

  void _enqueue(String jobId, String? lessonId) {
    if (_queue.contains(jobId) || _running == jobId) return;
    _queue.add(jobId);
    _set(JobView(jobId: jobId, lessonId: lessonId, step: null, progress: 0, state: JobState.queued));
    unawaited(_pump());
  }

  Future<void> _pump() async {
    if (_running != null || _queue.isEmpty) return;
    final jobId = _queue.removeAt(0);
    _running = jobId;
    try {
      await _run(jobId);
    } finally {
      _running = null;
      _call = null;
      unawaited(_pump());
    }
  }

  Future<void> _run(String jobId) async {
    final job = await (_db.select(_db.jobs)..where((j) => j.id.equals(jobId))).getSingleOrNull();
    if (job == null) return;
    final lessonId = job.lessonId;
    final cp = _Checkpoint.parse(job.checkpointJson);
    final jobDir = _paths.jobDir(jobId);
    await jobDir.create(recursive: true);

    final steps = _stepsOf(cp.data);
    double base = 0;
    for (final step in steps) {
      final weight = _weightOf(step, steps);
      if (_disposed) return;
      if (_cancelRequested.contains(jobId)) break;
      if (cp.done.contains(step.name)) {
        base += weight;
        continue;
      }
      await _record(jobId, stage: step.jobStage, progress: base);
      _set(JobView(jobId: jobId, lessonId: lessonId, step: step, progress: base));
      void onFraction(double f) {
        _set(JobView(jobId: jobId, lessonId: lessonId, step: step, progress: base + weight * f.clamp(0, 1)));
      }

      final clock = Stopwatch()..start();
      try {
        for (var attempt = 1;; attempt++) {
          try {
            await _runStep(step, jobId, lessonId, cp, jobDir, onFraction);
            break;
          } on WorkerException catch (e) {
            // The worker died under us (not our cancel): stages are idempotent, so run it again.
            if (e.code != 'worker_crashed' || attempt >= 3 || _cancelRequested.contains(jobId)) rethrow;
            debugPrint('worker crashed during ${step.name}; retrying (attempt ${attempt + 1})');
          }
        }
      } on WorkerException catch (e) {
        if (_disposed) return;
        if (_cancelRequested.contains(jobId)) break;
        // Cancelled without the user asking: the worker was stopped under us
        // (shutdown). Leave the job as it is so it resumes later.
        if (e.cancelled) return;
        await _fail(jobId, lessonId, e, base);
        return;
      } catch (e, st) {
        if (_disposed) return;
        if (_cancelRequested.contains(jobId) || isImportCancelled(e)) break;
        debugPrint('import step ${step.name} failed: $e\n$st');
        await _fail(jobId, lessonId, _describe(e), base);
        return;
      }
      if (_disposed) return;
      cp.markDone(step);
      // Work time on this PC, for the next import's estimate.
      cp.data['elapsedMs'] = ((cp.data['elapsedMs'] as num?) ?? 0) + clock.elapsedMilliseconds;
      base += weight;
      await (_db.update(_db.jobs)..where((j) => j.id.equals(jobId))).write(JobsCompanion(
        checkpointJson: Value(cp.encode()),
        progress: Value(base),
        updatedAt: Value(DateTime.now().toUtc()),
      ));
    }

    if (_disposed) return;
    if (_cancelRequested.contains(jobId)) {
      await _discard(jobId);
      return;
    }
    if (!steps.every((s) => cp.done.contains(s.name))) return;
    // The worker's intermediate files are no longer needed (a script's
    // recording is stored as the lesson's media); the lesson keeps
    // audio.wav for editing and re-timing.
    for (final name in ['transcript.partial.jsonl', 'probe.json', 'synth.wav']) {
      final f = File(p.join(jobDir.path, name));
      if (await f.exists()) await f.delete();
    }
    final status = cp.data['needsReview'] == true ? 'needs_review' : 'ready';
    await _record(jobId, stage: status, progress: 1);
    _set(JobView(jobId: jobId, lessonId: lessonId, step: null, progress: 1, state: JobState.done));
  }

  /// For a video file, its audio track copied into a file of its own (in
  /// [jobDir]), so Echo doesn't store the picture; null for audio files, or
  /// when that fails (the whole file is then stored, and decoding reports
  /// any real problem).
  Future<File?> _audioTrackOf(File source, Directory jobDir) async {
    if (!videoExtensions.contains(p.extension(source.path).toLowerCase().replaceFirst('.', ''))) return null;
    final worker = ref.read(workerClientProvider);
    if (worker == null) return null;
    await jobDir.create(recursive: true);
    final dest = File(p.join(jobDir.path, 'source-audio.mka'));
    final call = worker.start('media.extract_audio', {'path': source.path, 'dest': dest.path});
    _call = call;
    try {
      await call.result;
      return dest;
    } on WorkerException catch (e) {
      if (e.cancelled) rethrow;
      debugPrint('Import: keeping the whole file, the audio track could not be copied: $e');
      return null;
    }
  }

  Future<void> _runStep(
    ImportStep step,
    String jobId,
    String? lessonId,
    _Checkpoint cp,
    Directory jobDir,
    void Function(double) onFraction,
  ) async {
    switch (step) {
      case ImportStep.synthesize:
        final worker = _worker();
        final call = worker.start('lesson.stage', {'stage': step.name, 'job_dir': jobDir.path, 'script': cp.data['script']});
        _call = call;
        final sub = call.progress.listen((pr) => onFraction(pr.fraction ?? 0));
        try {
          await call.result;
        } finally {
          unawaited(sub.cancel());
        }
      case ImportStep.copy:
        // A script's source is the recording the voice just made.
        final source = File(cp.data['source'] as String? ?? p.join(jobDir.path, 'synth.wav'));
        if (!await source.exists()) {
          throw WorkerException('decode_failed', 'The file is no longer at ${source.path}.', 'Move it back, or import it again.');
        }
        // From a video, keep only the sound: its audio track, unchanged.
        final audioOnly = await _audioTrackOf(source, jobDir);
        final stored = await MediaStore(_paths).import(audioOnly ?? source,
            onProgress: onFraction, isCancelled: () => _cancelRequested.contains(jobId));
        if (audioOnly != null) await audioOnly.delete().catchError((_) => audioOnly);
        cp.data['media'] = {'path': stored.relativePath, 'sha256': stored.sha256, 'bytes': stored.bytes};
        await (_db.update(_db.jobs)..where((j) => j.id.equals(jobId))).write(JobsCompanion(inputHash: Value(stored.sha256)));
      case ImportStep.prepare:
      case ImportStep.transcribe:
      case ImportStep.align:
      case ImportStep.speakers:
      case ImportStep.segment:
        final worker = _worker();
        final media = (cp.data['media'] as Map).cast<String, dynamic>();
        final call = worker.start('lesson.stage', {
          'stage': step.name,
          'job_dir': jobDir.path,
          'source': _paths.absolute(media['path'] as String),
          'source_sha256': media['sha256'],
        });
        _call = call;
        final sub = call.progress.listen((pr) => onFraction(pr.fraction ?? 0));
        try {
          final result = await call.result;
          if (step == ImportStep.prepare) cp.data['probe'] = result;
          if (step == ImportStep.segment) cp.data['needsReview'] = result['needs_review'] == true;
        } finally {
          // Not awaited: the call's progress stream is already closed.
          unawaited(sub.cancel());
        }
      case ImportStep.features:
        final media = (cp.data['media'] as Map).cast<String, dynamic>();
        await _paths.features.create(recursive: true);
        final out = p.join(_paths.features.path, '${media['sha256']}.ecft');
        if (!await File(out).exists()) {
          final tmp = '$out.part';
          await analyzeFeatures(p.join(jobDir.path, 'audio.wav'), tmp);
          await File(tmp).rename(out);
        }
        cp.data['features'] = _paths.relative(out);
        onFraction(1);
      case ImportStep.save:
        await _save(jobId, lessonId!, cp, jobDir);
    }
  }

  WorkerClient _worker() {
    final worker = ref.read(workerClientProvider);
    if (worker == null) {
      throw const WorkerException(
        'worker_unavailable',
        'Echo\'s speech worker isn\'t installed.',
        'Reinstall Echo. For development, create workers/echo_worker/.venv (see README).',
      );
    }
    return worker;
  }

  Future<void> _save(String jobId, String lessonId, _Checkpoint cp, Directory jobDir) async {
    final lesson = (jsonDecode(await File(p.join(jobDir.path, 'lesson.json')).readAsString()) as Map).cast<String, dynamic>();
    final media = (cp.data['media'] as Map).cast<String, dynamic>();
    final probe = (cp.data['probe'] as Map?)?.cast<String, dynamic>() ?? const {};
    final featuresRel = cp.data['features'] as String?;
    FeatureFile? features;
    if (featuresRel != null) {
      features = FeatureFile.parse(await File(_paths.absolute(featuresRel)).readAsBytes());
    }
    // A step can run twice after a crash between saving and the checkpoint:
    // drop any revision an earlier attempt wrote for this lesson. A lesson
    // voiced again keeps the revisions it had (and the practice on them).
    final keep = {...(cp.data['keepRevisions'] as List? ?? const []).cast<String>()};
    await _db.transaction(() async {
      final existing = await (_db.select(_db.revisions)..where((r) => r.lessonId.equals(lessonId))).get();
      for (final r in existing) {
        if (!keep.contains(r.id)) await (_db.delete(_db.revisions)..where((x) => x.id.equals(r.id))).go();
      }
      // Speakers no kept sentence still refers to.
      final used = keep.isEmpty
          ? const <String>{}
          : {
              for (final s in await (_db.select(_db.segments)..where((s) => s.revisionId.isIn(keep) & s.speakerId.isNotNull())).get())
                s.speakerId!,
            };
      await (_db.delete(_db.speakers)..where((s) => s.lessonId.equals(lessonId) & s.id.isNotIn(used))).go();
    });
    final mediaId = 'media-${media['sha256']}';
    await _db.into(_db.mediaItems).insert(
          MediaItemsCompanion.insert(
            id: mediaId,
            relativePath: media['path'] as String,
            checksum: media['sha256'] as String,
            durationUs: (((probe['decoded_seconds'] ?? probe['duration'] ?? 0) as num) * 1e6).round(),
            channels: (probe['channels'] as num?)?.toInt() ?? 1,
            sampleRate: (probe['sample_rate'] as num?)?.toInt() ?? 16000,
            origin: cp.data['script'] != null ? 'tts' : 'import',
            createdAt: DateTime.now().toUtc(),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await importLessonJson(
      _db,
      lessonId: lessonId,
      mediaId: mediaId,
      lesson: lesson,
      features: features,
      featuresPath: featuresRel,
      script: cp.data['script'] == null ? null : lessonScriptFromJson((cp.data['script'] as Map).cast<String, dynamic>()),
    );
  }

  Future<void> _fail(String jobId, String? lessonId, WorkerException e, double progress) async {
    await (_db.update(_db.jobs)..where((j) => j.id.equals(jobId))).write(JobsCompanion(
      stage: const Value('failed'),
      error: Value(jsonEncode(e.toJson())),
      progress: Value(progress),
      updatedAt: Value(DateTime.now().toUtc()),
    ));
    if (lessonId != null) {
      await (_db.update(_db.lessons)..where((l) => l.id.equals(lessonId))).write(const LessonsCompanion(status: Value('failed')));
    }
    _set(JobView(jobId: jobId, lessonId: lessonId, step: null, progress: progress, error: e, state: JobState.failed));
  }

  Future<void> _discard(String jobId) async {
    _cancelRequested.remove(jobId);
    final job = await (_db.select(_db.jobs)..where((j) => j.id.equals(jobId))).getSingleOrNull();
    await (_db.update(_db.jobs)..where((j) => j.id.equals(jobId))).write(JobsCompanion(
      stage: const Value('cancelled'),
      updatedAt: Value(DateTime.now().toUtc()),
    ));
    if (job?.lessonId != null) {
      await (_db.delete(_db.lessons)..where((l) => l.id.equals(job!.lessonId!))).go();
    }
    final dir = _paths.jobDir(jobId);
    if (await dir.exists()) await dir.delete(recursive: true);
    if (!_disposed) state = {...state}..remove(jobId);
  }

  Future<void> _record(String jobId, {required String stage, required double progress}) =>
      (_db.update(_db.jobs)..where((j) => j.id.equals(jobId))).write(JobsCompanion(
        stage: Value(stage),
        progress: Value(progress),
        updatedAt: Value(DateTime.now().toUtc()),
      ));

  void _set(JobView v) {
    if (!_disposed) state = {...state, v.jobId: v};
  }

  static WorkerException _describe(Object e) => switch (e) {
        FileSystemException(:final message, :final path) =>
          WorkerException('io', 'Echo couldn\'t read or write a file: $message${path == null ? '' : ' ($path)'}.', 'Check there is free disk space.'),
        _ => WorkerException('internal', '$e', 'This is a bug in Echo.'),
      };

  static String _titleFrom(String path) {
    final base = p.basenameWithoutExtension(path).replaceAll(RegExp(r'[_\-.]+'), ' ').trim();
    if (base.isEmpty) return 'New lesson';
    return base[0].toUpperCase() + base.substring(1);
  }
}

final jobRunnerProvider = NotifierProvider<JobRunner, Map<String, JobView>>(JobRunner.new);

/// The idiom set lesson [lessonId] was voiced from; null when it was not
/// (a recording, or a conversation).
Future<IdiomSet?> idiomSetOf(EchoDatabase db, String lessonId) async {
  final script = await lessonScriptOf(db, lessonId);
  return script is IdiomSet ? script : null;
}

/// The conversation lesson [lessonId] was voiced from, or null.
Future<Conversation?> conversationOf(EchoDatabase db, String lessonId) async {
  final script = await lessonScriptOf(db, lessonId);
  return script is Conversation ? script : null;
}

/// The script lesson [lessonId] was voiced from: its job's script on the
/// PC; on a phone (no job), read back from the current revision.
Future<LessonScript?> lessonScriptOf(EchoDatabase db, String lessonId) async {
  final lesson = await (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).getSingleOrNull();
  if (lesson == null || lesson.sourceType != 'script') return null;
  final job = await (db.select(db.jobs)
        ..where((j) => j.lessonId.equals(lessonId) & j.operation.equals(importOperation))
        ..limit(1))
      .getSingleOrNull();
  final script = job == null ? null : _Checkpoint.parse(job.checkpointJson).data['script'];
  if (script is Map) {
    return switch (lessonScriptFromJson(script.cast<String, dynamic>())) {
      IdiomSet(:final voice, :final speed, :final idioms) => IdiomSet(title: lesson.title, voice: voice, speed: speed, idioms: idioms),
      Conversation c => Conversation(title: lesson.title, speed: c.speed, speakers: c.speakers, turns: c.turns, idioms: c.idioms),
      final other => other,
    };
  }
  final rev = lesson.activeRevisionId == null
      ? null
      : await (db.select(db.revisions)..where((r) => r.id.equals(lesson.activeRevisionId!))).getSingleOrNull();
  if (rev?.originalText == null) return null;
  if (lesson.tagsJson.contains('"Conversation"')) {
    // Voices from the lesson's speakers; the learner from its lines' notes.
    final speakers = await (db.select(db.speakers)..where((s) => s.lessonId.equals(lessonId))).get();
    final rows = await (db.select(db.segments)..where((s) => s.revisionId.equals(rev!.id) & s.type.equals('sentence'))).get();
    final me = {
      for (final r in rows)
        if (r.detailJson != null) TurnNote.fromJson(jsonDecode(r.detailJson!)),
    }.whereType<TurnNote>().where((n) => n.me).map((n) => n.name.toLowerCase()).toSet();
    final c = conversationFrom(parseConversation(rev!.originalText!), title: lesson.title);
    return Conversation(
      title: c.title,
      speed: c.speed,
      turns: c.turns,
      idioms: c.idioms,
      speakers: [
        for (final s in c.speakers)
          s.copyWith(
            voice: speakers.where((x) => x.label.toLowerCase() == s.name.toLowerCase()).firstOrNull?.voiceId ?? s.voice,
            me: me.isEmpty ? s.me : me.contains(s.name.toLowerCase()),
          ),
      ],
    );
  }
  return IdiomSet(title: lesson.title, voice: voiceById(rev!.voice).id, idioms: parseIdioms(rev.originalText!));
}

/// Seconds of preparation per second of audio on this PC: the median over
/// finished imports, or a conservative guess before the first one.
final importSpeedProvider = FutureProvider<double>((ref) async {
  final db = ref.watch(databaseProvider);
  final jobs = await (db.select(db.jobs)
        ..where((j) => j.operation.equals('import') & j.stage.isIn(const ['ready', 'needs_review'])))
      .get();
  final ratios = <double>[];
  for (final j in jobs) {
    final cp = _Checkpoint.parse(j.checkpointJson).data;
    if (cp['script'] != null) continue; // voiced, not transcribed: says nothing about recordings
    final elapsed = (cp['elapsedMs'] as num?)?.toDouble();
    final probe = (cp['probe'] as Map?)?.cast<String, dynamic>();
    final seconds = ((probe?['decoded_seconds'] ?? probe?['duration']) as num?)?.toDouble();
    if (elapsed != null && seconds != null && seconds > 5) ratios.add(elapsed / 1000 / seconds);
  }
  if (ratios.isEmpty) return defaultImportSpeed;
  ratios.sort();
  return ratios[ratios.length ~/ 2];
});

const defaultImportSpeed = 0.6;
