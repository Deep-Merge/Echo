import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:echo_native/echo_native.dart';

import '../../data/app_paths.dart';
import '../../data/db/database.dart' hide Comparison;
import '../../practice/coach.dart';
import '../../practice/compare.dart';
import '../../practice/prosody.dart';
import '../../practice/take_analysis.dart';

/// The learner's settings the coach needs.
class LearnerProfile {
  const LearnerProfile({this.goal = Goal.meetings, this.baselineHz});
  final Goal goal;

  /// From calibration; null until measured (the take's own median is used).
  final double? baselineHz;
}

Future<LearnerProfile> loadLearnerProfile(EchoDatabase db) async {
  final p = await (db.select(db.profiles)..limit(1)).getSingleOrNull();
  return LearnerProfile(goal: goalFromName(p?.goal), baselineHz: p?.baselineHz);
}

/// Attempt status from the signal check (attempts.status).
String attemptStatus(QualityReport? q) {
  if (q == null) return 'ok';
  final f = q.flags;
  if (f.contains(QualityFlag.noSpeech)) return 'no_speech';
  if (f.contains(QualityFlag.interrupted)) return 'interrupted';
  if (f.contains(QualityFlag.clipping)) return 'clipped';
  if (f.contains(QualityFlag.tooQuiet)) return 'low_signal';
  return 'ok';
}

Map<String, Object?> qualityJson(QualityReport q) => {
  'peakDbfs': q.peakDbfs,
  'clipFraction': q.clipFraction,
  'noiseFloorDb': q.noiseFloorDb,
  'speechLevelDb': q.speechLevelDb,
  'snrDb': q.snrDb,
  'dropouts': q.dropouts,
  'flags': [for (final f in q.flags) f.name],
}..updateAll((k, v) => v is double && !v.isFinite ? null : v);

/// Writes a take with its comparison and cues. The WAV at [takePath] is
/// already on disk under [AppPaths.takes].
Future<void> saveAttempt(
  EchoDatabase db,
  AppPaths paths, {
  required String attemptId,
  required String segmentId,
  required String revisionId,
  required String mode,
  required double speed,
  required String takePath,
  required QualityReport? quality,
  required Comparison comparison,
  required Coaching coaching,
  required DateTime now,
  String? sentenceKey,
  int? wordFirst,
  int? wordEnd,
  String? analysisJson,
}) async {
  final bytes = File(takePath).readAsBytesSync();
  final (rate, channels, durationUs) = wavInfo(bytes);
  await db.transaction(() async {
    final mediaId = 'take-$attemptId';
    await db
        .into(db.mediaItems)
        .insert(
          MediaItemsCompanion.insert(
            id: mediaId,
            relativePath: paths.relative(takePath),
            checksum: sha256.convert(bytes).toString(),
            durationUs: durationUs,
            channels: channels,
            sampleRate: rate,
            origin: 'take',
            createdAt: now,
          ),
        );
    await db
        .into(db.attempts)
        .insert(
          AttemptsCompanion.insert(
            id: attemptId,
            segmentId: segmentId,
            revisionId: revisionId,
            mode: mode,
            speed: Value(speed),
            takeMediaId: Value(mediaId),
            qualityJson: Value(quality == null ? null : jsonEncode(qualityJson(quality))),
            status: attemptStatus(quality),
            createdAt: now,
            sentenceKey: Value(sentenceKey),
            wordFirst: Value(wordFirst),
            wordEnd: Value(wordEnd),
            analysisJson: Value(analysisJson),
          ),
        );
    final comparisonId = 'cmp-$attemptId';
    await db
        .into(db.comparisons)
        .insert(
          ComparisonsCompanion.insert(
            id: comparisonId,
            attemptId: attemptId,
            engineVersion: compareEngineVersion,
            timeMap: Value(comparison.timeMap?.toBytes()),
            coverage: comparison.coverage,
            metricsJson: jsonEncode({...comparison.metricsJson(), 'cue': coaching.primary.templateId}),
            evidenceJson: jsonEncode(comparison.evidenceJson()),
          ),
        );
    var n = 0;
    for (final cue in [coaching.primary, ...coaching.more]) {
      await db
          .into(db.feedbackItems)
          .insert(
            FeedbackItemsCompanion.insert(
              id: '$comparisonId-${n++}',
              comparisonId: comparisonId,
              category: cue.category.name,
              wordsJson: jsonEncode(cue.words),
              refStartUs: cue.refStartUs,
              refEndUs: cue.refEndUs,
              takeStartUs: Value(cue.takeStartUs),
              takeEndUs: Value(cue.takeEndUs),
              confidence: cue.confidence,
              templateId: cue.templateId,
              message: cue.message,
            ),
          );
    }
  });
}

/// Undo last take: the attempt, its comparison, cues, media row and file.
Future<void> deleteAttempt(EchoDatabase db, AppPaths paths, String attemptId) async {
  final attempt = await (db.select(db.attempts)..where((a) => a.id.equals(attemptId))).getSingleOrNull();
  if (attempt == null) return;
  final media = attempt.takeMediaId == null ? null : await (db.select(db.mediaItems)..where((m) => m.id.equals(attempt.takeMediaId!))).getSingleOrNull();
  await db.transaction(() async {
    await (db.delete(db.attempts)..where((a) => a.id.equals(attemptId))).go();
    if (media != null) await (db.delete(db.mediaItems)..where((m) => m.id.equals(media.id))).go();
  });
  if (media != null) {
    final f = File(paths.absolute(media.relativePath));
    if (f.existsSync()) f.deleteSync();
  }
}

/// Observation kinds the learner has been told about on at least two
/// different days (plan §6.4 recurrence bonus).
Future<Set<String>> recurringKinds(EchoDatabase db) async {
  final rows = await db
      .customSelect(
        'SELECT f.template_id AS t, a.created_at AS d FROM feedback_items f '
        'JOIN comparisons c ON c.id = f.comparison_id JOIN attempts a ON a.id = c.attempt_id',
        readsFrom: {db.feedbackItems, db.comparisons, db.attempts},
      )
      .get();
  final days = <String, Set<int>>{};
  for (final r in rows) {
    final kind = templateFamilies[templateFamily(r.read<String>('t'))];
    if (kind == null) continue;
    (days[kind] ??= {}).add(r.read<int>('d') ~/ 86400);
  }
  return {
    for (final e in days.entries)
      if (e.value.length >= 2) e.key,
  };
}

/// (sample rate, channels, duration) of a PCM WAV.
(int, int, int) wavInfo(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  var pos = 12, rate = 16000, channels = 1, bits = 16, dataLen = 0;
  while (pos + 8 <= bytes.length) {
    final id = String.fromCharCodes(bytes.sublist(pos, pos + 4));
    final len = data.getUint32(pos + 4, Endian.little);
    if (id == 'fmt ' && pos + 24 <= bytes.length) {
      channels = data.getUint16(pos + 10, Endian.little);
      rate = data.getUint32(pos + 12, Endian.little);
      bits = data.getUint16(pos + 22, Endian.little);
    } else if (id == 'data') {
      dataLen = len.clamp(0, bytes.length - pos - 8);
      break;
    }
    pos += 8 + len + (len & 1);
  }
  final frameBytes = channels * (bits ~/ 8);
  final frames = frameBytes == 0 ? 0 : dataLen ~/ frameBytes;
  return (rate, channels, rate == 0 ? 0 : frames * 1000000 ~/ rate);
}

/// A take's analysis as kept with it: the words heard and its pitch frames.
String takeAnalysisJson(TakeAnalysis? content, ProsodyTrack? track) => jsonEncode({
  if (content != null) 'content': content.toJson(),
  if (track != null) 'pitch': {'hop_us': track.hopUs, 'hz': _floats(track.hz), 'confidence': _floats(track.confidence), 'db': _floats(track.intensityDb)},
});

String _floats(Float32List f) => base64Encode(Uint8List.sublistView(Float32List.fromList(f)));
Float32List _unfloats(String s) => Float32List.sublistView(Uint8List.fromList(base64Decode(s)));

/// A take kept from an earlier visit, as [loadSavedTakes] finds it.
class SavedTake {
  const SavedTake({
    required this.attemptId,
    required this.sentenceKey,
    required this.wordFirst,
    required this.wordEnd,
    required this.mode,
    required this.status,
    required this.path,
    required this.content,
    required this.pitch,
  });
  final String attemptId;
  final String sentenceKey;
  final int? wordFirst;
  final int? wordEnd;
  final String mode;
  final String status;
  final String path;
  final TakeAnalysis? content;

  /// hop µs, hz, confidence, dB; null when nothing was heard.
  final (int, Float32List, Float32List, Float32List)? pitch;

  ProsodyTrack? track(double baselineHz) => pitch == null ? null : ProsodyTrack(hopUs: pitch!.$1, hz: pitch!.$2, confidence: pitch!.$3, intensityDb: pitch!.$4, baselineHz: baselineHz);
}

/// Takes of the sentences [keys] name, oldest first, wherever they were
/// made (the sentence's lesson or a group holding it): the ones that can be
/// reopened, with their recording still on disk.
Future<List<SavedTake>> loadSavedTakes(EchoDatabase db, AppPaths paths, Iterable<String> keys) async {
  final list = keys.toSet().toList();
  if (list.isEmpty) return const [];
  final rows = await db
      .customSelect(
        'SELECT a.id, a.sentence_key AS k, a.word_first AS f, a.word_end AS e, a.mode AS m, a.status AS s, a.analysis_json AS j, '
        'm.relative_path AS p FROM attempts a JOIN media_items m ON m.id = a.take_media_id '
        'WHERE a.analysis_json IS NOT NULL AND a.sentence_key IN (${List.filled(list.length, '?').join(', ')}) '
        'ORDER BY a.created_at, a.rowid',
        variables: [for (final k in list) Variable.withString(k)],
      )
      .get();
  final out = <SavedTake>[];
  for (final r in rows) {
    final path = paths.absolute(r.read<String>('p'));
    if (!File(path).existsSync()) continue;
    try {
      final j = jsonDecode(r.read<String>('j')) as Map<String, dynamic>;
      final content = j['content'] == null ? null : TakeAnalysis.fromJson((j['content'] as Map).cast<String, dynamic>());
      final pitch = (j['pitch'] as Map?)?.cast<String, dynamic>();
      out.add(
        SavedTake(
          attemptId: r.read<String>('id'),
          sentenceKey: r.read<String>('k'),
          wordFirst: r.readNullable<int>('f'),
          wordEnd: r.readNullable<int>('e'),
          mode: r.read<String>('m'),
          status: r.read<String>('s'),
          path: path,
          content: content,
          pitch: pitch == null ? null : ((pitch['hop_us'] as num).toInt(), _unfloats(pitch['hz'] as String), _unfloats(pitch['confidence'] as String), _unfloats(pitch['db'] as String)),
        ),
      );
    } on Object catch (e) {
      // A take whose analysis can't be read is skipped, not fatal.
      assert(() {
        // ignore: avoid_print
        print('Echo: a saved take could not be read: $e');
        return true;
      }());
    }
  }
  return out;
}

/// The newest recording of sentence [key] (the whole sentence when there is
/// one), for playing it outside the Studio: (path, duration µs); null when
/// it was never recorded. Updates as takes are made and removed.
Stream<(String, int)?> latestTake(EchoDatabase db, AppPaths paths, String key) => db
    .customSelect(
      'SELECT m.relative_path AS p, m.duration_us AS d FROM attempts a JOIN media_items m ON m.id = a.take_media_id '
      "WHERE a.sentence_key = ? AND a.status != 'no_speech' "
      'ORDER BY (a.word_first IS NULL OR a.word_first = 0) DESC, a.created_at DESC, a.rowid DESC',
      variables: [Variable.withString(key)],
      readsFrom: {db.attempts, db.mediaItems},
    )
    .watch()
    .map((rows) {
      for (final r in rows) {
        final path = paths.absolute(r.read<String>('p'));
        if (File(path).existsSync()) return (path, r.read<int>('d'));
      }
      return null;
    });
