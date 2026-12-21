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
}) async {
  final bytes = File(takePath).readAsBytesSync();
  final (rate, channels, durationUs) = wavInfo(bytes);
  await db.transaction(() async {
    final mediaId = 'take-$attemptId';
    await db.into(db.mediaItems).insert(MediaItemsCompanion.insert(
          id: mediaId,
          relativePath: paths.relative(takePath),
          checksum: sha256.convert(bytes).toString(),
          durationUs: durationUs,
          channels: channels,
          sampleRate: rate,
          origin: 'take',
          createdAt: now,
        ));
    await db.into(db.attempts).insert(AttemptsCompanion.insert(
          id: attemptId,
          segmentId: segmentId,
          revisionId: revisionId,
          mode: mode,
          speed: Value(speed),
          takeMediaId: Value(mediaId),
          qualityJson: Value(quality == null ? null : jsonEncode(qualityJson(quality))),
          status: attemptStatus(quality),
          createdAt: now,
        ));
    final comparisonId = 'cmp-$attemptId';
    await db.into(db.comparisons).insert(ComparisonsCompanion.insert(
          id: comparisonId,
          attemptId: attemptId,
          engineVersion: compareEngineVersion,
          timeMap: Value(comparison.timeMap?.toBytes()),
          coverage: comparison.coverage,
          metricsJson: jsonEncode({...comparison.metricsJson(), 'cue': coaching.primary.templateId}),
          evidenceJson: jsonEncode(comparison.evidenceJson()),
        ));
    var n = 0;
    for (final cue in [coaching.primary, ...coaching.more]) {
      await db.into(db.feedbackItems).insert(FeedbackItemsCompanion.insert(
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
          ));
    }
  });
}

/// Undo last take: the attempt, its comparison, cues, media row and file.
Future<void> deleteAttempt(EchoDatabase db, AppPaths paths, String attemptId) async {
  final attempt = await (db.select(db.attempts)..where((a) => a.id.equals(attemptId))).getSingleOrNull();
  if (attempt == null) return;
  final media = attempt.takeMediaId == null
      ? null
      : await (db.select(db.mediaItems)..where((m) => m.id.equals(attempt.takeMediaId!))).getSingleOrNull();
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
  final rows = await db.customSelect(
    'SELECT f.template_id AS t, a.created_at AS d FROM feedback_items f '
    'JOIN comparisons c ON c.id = f.comparison_id JOIN attempts a ON a.id = c.attempt_id',
    readsFrom: {db.feedbackItems, db.comparisons, db.attempts},
  ).get();
  final days = <String, Set<int>>{};
  for (final r in rows) {
    final kind = templateFamilies[templateFamily(r.read<String>('t'))];
    if (kind == null) continue;
    (days[kind] ??= {}).add(r.read<int>('d') ~/ 86400);
  }
  return {for (final e in days.entries) if (e.value.length >= 2) e.key};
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
