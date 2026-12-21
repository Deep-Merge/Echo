import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:echo_native/echo_native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../data/app_paths.dart';
import '../../data/database_provider.dart';
import '../../data/db/database.dart';
import '../../practice/prosody.dart';

/// A thought group: words [first, end) of its sentence.
class StudioGroup {
  const StudioGroup(this.id, this.first, this.end);
  final String id;
  final int first;
  final int end;
}

class StudioSentence {
  StudioSentence({required this.id, required this.speakerId, required this.words, required this.groups});
  final String id;
  final String? speakerId;
  final List<SpokenWord> words;
  final List<StudioGroup> groups;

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
    if (words.isNotEmpty) sentences.add(StudioSentence(id: s.id, speakerId: s.speakerId, words: words, groups: groups));
  }
  if (sentences.isEmpty) throw const StudioLoadError('This lesson has no sentences yet. Open it in the editor to add some.');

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
    speakerLabels: {for (final sp in speakers) sp.id: sp.label},
  );
}

/// Practice state of a segment, for the groups column.
enum UnitStatus { fresh, practiced, matchedWithHelp, recalled }

/// Best status per segment id (sentences and groups) of a revision: a take
/// whose chosen cue was praise counts as a match; in Blind recall, as recalled.
final unitStatusProvider = StreamProvider.autoDispose.family<Map<String, UnitStatus>, String>((ref, revisionId) {
  final db = ref.watch(databaseProvider);
  return db
      .customSelect(
        'SELECT a.segment_id AS s, a.mode AS m, c.metrics_json AS j FROM attempts a '
        'LEFT JOIN comparisons c ON c.attempt_id = a.id WHERE a.revision_id = ?',
        variables: [Variable.withString(revisionId)],
        readsFrom: {db.attempts, db.comparisons},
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
      final id = r.read<String>('s');
      final old = out[id];
      if (old == null || s.index > old.index) out[id] = s;
    }
    return out;
  });
});
