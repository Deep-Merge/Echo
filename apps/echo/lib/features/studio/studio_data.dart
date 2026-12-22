import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:echo_native/echo_native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../data/app_paths.dart';
import '../../data/database_provider.dart';
import '../../data/db/database.dart';
import '../../data/jobs/job_runner.dart' show idiomSetOf;
import '../../data/lessons/idiom_set.dart';
import '../../practice/prosody.dart';

/// A thought group: words [first, end) of its sentence.
class StudioGroup {
  const StudioGroup(this.id, this.first, this.end);
  final String id;
  final int first;
  final int end;
}

class StudioSentence {
  StudioSentence({required this.id, required this.speakerId, required this.words, required this.groups, this.note});
  final String id;
  final String? speakerId;
  final List<SpokenWord> words;
  final List<StudioGroup> groups;

  /// In an idiom lesson: the idiom this sentence belongs to.
  final SentenceNote? note;

  int get startUs => words.first.startUs;
  int get endUs => words.last.endUs;
  String get text => words.map((w) => w.text).join(' ');
  int groupOf(int word) => groups.indexWhere((g) => word >= g.first && word < g.end);
}

/// Everything the Studio needs to show and practice one lesson.
class StudioLesson {
  StudioLesson({
    required this.lessonId,
    required this.title,
    required this.revisionId,
    required this.audioPath,
    required this.features,
    required this.baselines,
    required this.sentences,
    required this.speakerLabels,
    this.resumeSentence = 0,
    this.fromScript = false,
  });

  final String lessonId;
  final String title;
  final String revisionId;

  /// The 16 kHz audio the words were aligned on and the features measured
  /// from, so what is heard and what is drawn share one clock.
  final String audioPath;
  final FeatureFile features;

  /// Robust median pitch per speaker id (null key: whole recording).
  final Map<String?, double> baselines;
  final List<StudioSentence> sentences;
  final Map<String, String> speakerLabels;

  /// The sentence the learner was on when they last left this lesson.
  final int resumeSentence;

  /// Voiced from a script (an idiom set) rather than imported from a recording.
  final bool fromScript;

  /// Made from an idiom set: edited as idioms. Known from how the lesson was
  /// made, so it holds even when the Editor removed the tagged sentences.
  bool get isIdioms => fromScript || sentences.any((s) => s.note != null);

  late final _tracks = <String?, ProsodyTrack>{};

  /// The reference frames relative to [speakerId]'s own baseline.
  ProsodyTrack track(String? speakerId) => _tracks.putIfAbsent(
        speakerId,
        () => ProsodyTrack(
          hopUs: features.hopUs,
          hz: features.hz,
          confidence: features.confidence,
          intensityDb: features.intensityDb,
          baselineHz: baselines[speakerId] ?? baselines[null]!,
        ),
      );
}

class StudioLoadError implements Exception {
  const StudioLoadError(this.message);
  final String message;
  @override
  String toString() => message;
}

final studioLessonProvider = FutureProvider.autoDispose.family<StudioLesson, String>((ref, lessonId) async {
  final db = ref.watch(databaseProvider);
  final paths = ref.watch(appPathsProvider);
  return loadStudioLesson(db, paths, lessonId);
});

Future<StudioLesson> loadStudioLesson(EchoDatabase db, AppPaths paths, String lessonId) async {
  final lesson = await (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).getSingleOrNull();
  if (lesson == null) throw const StudioLoadError('This lesson no longer exists.');
  final revisionId = lesson.activeRevisionId;
  if (revisionId == null) throw const StudioLoadError('This lesson is still being prepared.');
  final revision = await (db.select(db.revisions)..where((r) => r.id.equals(revisionId))).getSingle();

  final job = await (db.select(db.jobs)
        ..where((j) => j.lessonId.equals(lessonId) & j.operation.equals('import'))
        ..limit(1))
      .getSingleOrNull();
  final audio = job == null ? null : p.join(paths.jobDir(job.id).path, 'audio.wav');
  if (audio == null || !File(audio).existsSync()) {
    throw const StudioLoadError("This lesson's audio is missing. Import the file again to practice it.");
  }

  final track = revision.mediaId == null
      ? null
      : await (db.select(db.featureTracks)
            ..where((f) => f.mediaId.equals(revision.mediaId!) & f.kind.equals('pitch'))
            ..limit(1))
          .getSingleOrNull();
  final featureFile = track == null ? null : File(paths.absolute(track.cachePath));
  if (featureFile == null || !featureFile.existsSync()) {
    throw const StudioLoadError("This lesson's pitch analysis is missing. Import the file again to practice it.");
  }
  final features = FeatureFile.parse(featureFile.readAsBytesSync()); // small; sync keeps tests simple

  final speakers = await (db.select(db.speakers)..where((s) => s.lessonId.equals(lessonId))).get();
  final rows = await (db.select(db.segments)..where((s) => s.revisionId.equals(revisionId))).get();
  final children = <String?, List<Segment>>{};
  for (final r in rows) {
    (children[r.parentId] ??= []).add(r);
  }
  for (final list in children.values) {
    list.sort((a, b) => a.ordinal.compareTo(b.ordinal));
  }
  List<Segment> kids(String? id, String type) => [for (final c in children[id] ?? const <Segment>[]) if (c.type == type) c];

  final sentences = <StudioSentence>[];
  for (final s in kids(null, 'sentence')) {
    final words = <SpokenWord>[];
    final groups = <StudioGroup>[];
    for (final g in kids(s.id, 'group')) {
      final first = words.length;
      for (final w in kids(g.id, 'word')) {
        words.add(SpokenWord(
          w.segmentText,
          w.startUs,
          w.endUs,
          syllables: [for (final y in kids(w.id, 'syllable')) Syllable(y.startUs, y.endUs, stress: y.dictStress)],
        ));
      }
      if (words.length > first) groups.add(StudioGroup(g.id, first, words.length));
    }
    if (words.isNotEmpty) {
      sentences.add(StudioSentence(id: s.id, speakerId: s.speakerId, words: words, groups: groups, note: _note(s.detailJson)));
    }
  }
  if (sentences.isEmpty) throw const StudioLoadError('This lesson has no sentences yet. Open it in the editor to add some.');

  // Before the Editor kept sentence notes, saving an idiom lesson there
  // dropped them all: find each sentence again in the set it was voiced from.
  if (lesson.sourceType == 'script' && sentences.any((s) => s.note == null)) {
    final set = await idiomSetOf(db, lessonId);
    if (set != null) {
      for (final (k, s) in sentences.indexed) {
        if (s.note != null) continue;
        final note = noteOf(set.idioms, s.text);
        if (note != null) sentences[k] = StudioSentence(id: s.id, speakerId: s.speakerId, words: s.words, groups: s.groups, note: note);
      }
    }
  }

  final whole = features.medianHz > 0 ? features.medianHz : (track?.baselineHz ?? 150.0);
  return StudioLesson(
    lessonId: lessonId,
    title: lesson.title,
    revisionId: revisionId,
    audioPath: audio,
    features: features,
    baselines: {
      null: whole,
      for (final sp in speakers)
        if (sp.baselineHz != null && sp.baselineHz! > 0) sp.id: sp.baselineHz!,
    },
    sentences: sentences,
    // Only the voices of this version: a lesson voiced again keeps its old one for history.
    speakerLabels: {
      for (final sp in speakers)
        if (sentences.any((s) => s.speakerId == sp.id)) sp.id: sp.label,
    },
    resumeSentence: resumeIndex(lesson.lastPositionJson, sentences),
    fromScript: lesson.sourceType == 'script',
  );
}

SentenceNote? _note(String? json) {
  if (json == null) return null;
  try {
    return SentenceNote.fromJson(jsonDecode(json));
  } on FormatException {
    return null;
  }
}

/// Where to reopen a lesson, from what [positionJson] recorded: the same
/// sentence by id (the transcript may have been edited since), else the same
/// number, else the start.
int resumeIndex(String? positionJson, List<StudioSentence> sentences) {
  if (positionJson == null || sentences.isEmpty) return 0;
  try {
    final m = jsonDecode(positionJson) as Map;
    final byId = sentences.indexWhere((s) => s.id == m['sentence_id']);
    if (byId >= 0) return byId;
    final n = m['sentence'];
    return n is int ? n.clamp(0, sentences.length - 1) : 0;
  } catch (_) {
    return 0;
  }
}

/// The JSON [resumeIndex] reads back.
String positionJson(int sentence, String sentenceId) => jsonEncode({'sentence': sentence, 'sentence_id': sentenceId});

/// Practice state of a segment, for the groups column.
enum UnitStatus { fresh, practiced, matchedWithHelp, recalled }

/// Best status per segment id (sentences and groups) of a revision: a take
/// whose chosen cue was praise counts as a match; in Blind recall, as recalled.
final unitStatusProvider = StreamProvider.autoDispose.family<Map<String, UnitStatus>, String>((ref, revisionId) {
  final db = ref.watch(databaseProvider);
  return db
      .customSelect(
        'SELECT a.segment_id AS s, a.mode AS m, c.metrics_json AS j, sg.type AS t, sg.parent_id AS parent FROM attempts a '
        'LEFT JOIN comparisons c ON c.attempt_id = a.id LEFT JOIN segments sg ON sg.id = a.segment_id '
        'WHERE a.revision_id = ?',
        variables: [Variable.withString(revisionId)],
        readsFrom: {db.attempts, db.comparisons, db.segments},
      )
      .watch()
      .map((rows) {
    final out = <String, UnitStatus>{};
    for (final r in rows) {
      final json = r.readNullable<String>('j');
      final cue = json == null ? null : (jsonDecode(json) as Map)['cue'] as String?;
      final matched = cue != null && cue.startsWith('match.');
      final s = !matched
          ? UnitStatus.practiced
          : (r.read<String>('m') == 'blind_recall' ? UnitStatus.recalled : UnitStatus.matchedWithHelp);
      void raise(String id, UnitStatus s) {
        final old = out[id];
        if (old == null || s.index > old.index) out[id] = s;
      }

      raise(r.read<String>('s'), s);
      // Practising part of a sentence counts as practising the sentence; a
      // match only counts for the part that matched.
      final parent = r.readNullable<String>('parent');
      if (r.readNullable<String>('t') == 'group' && parent != null) raise(parent, UnitStatus.practiced);
    }
    return out;
  });
});
