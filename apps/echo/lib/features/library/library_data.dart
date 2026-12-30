import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/drift.dart' show Selectable;
import 'package:echo_native/echo_native.dart' show FeatureFile;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/app_paths.dart';
import '../../data/database_provider.dart';
import '../../data/db/database.dart' show EchoDatabase;
import '../../platform/worker/worker_client.dart';

/// Everything a Library card shows, from one query.
@immutable
class LessonSummary {
  const LessonSummary({
    required this.id,
    required this.title,
    required this.status,
    required this.sourceType,
    this.conversation = false,
    required this.favorite,
    required this.createdAt,
    this.lastOpenedAt,
    this.lastPractisedAt,
    required this.speakers,
    this.durationUs,
    this.featuresPath,
    this.text,
    this.jobId,
    this.jobStage,
    this.jobProgress,
    this.jobError,
    this.sentences = 0,
    this.practised = 0,
    this.matched = 0,
  });

  final String id;
  final String title;

  /// preparing | needs_review | ready | failed | archived
  final String status;
  final String sourceType;

  /// Voiced from a conversation (a script lesson tagged so).
  final bool conversation;
  final bool favorite;
  final DateTime createdAt;
  final DateTime? lastOpenedAt;

  /// The last take of any of its sentences; null if never practised.
  final DateTime? lastPractisedAt;
  final int speakers;
  final int? durationUs;
  final String? featuresPath;
  final String? text;
  final String? jobId;
  final String? jobStage;
  final double? jobProgress;
  final WorkerException? jobError;

  /// Practice progress: sentences in the lesson, those with at least one
  /// take (of the sentence or a part of it), and those a whole-sentence
  /// take matched.
  final int sentences;
  final int practised;
  final int matched;

  bool get preparing => status == 'preparing';
  bool get failed => status == 'failed';
  bool get needsReview => status == 'needs_review';
  bool get openable => status == 'ready' || status == 'needs_review';

  /// Share of its sentences practised, 0 to 1.
  double get progress => sentences == 0 ? 0 : practised / sentences;

  bool matches(String query) {
    if (query.trim().isEmpty) return true;
    final q = query.toLowerCase().trim();
    return title.toLowerCase().contains(q) || (text?.toLowerCase().contains(q) ?? false);
  }
}

final lessonSummariesProvider = StreamProvider<List<LessonSummary>>((ref) => lessonSummaries(ref.watch(databaseProvider)).watch());

/// Every lesson but the archived, most recently opened first.
Selectable<LessonSummary> lessonSummaries(EchoDatabase db) => db
    .customSelect(
      '''
        SELECT l.id, l.title, l.status, l.source_type, l.tags_json, l.favorite, l.created_at, l.last_opened_at,
               (SELECT MAX(a.created_at) FROM attempts a
                 WHERE substr(a.sentence_key, 1, length(l.id) + 1) = l.id || '|') AS last_practised,
               (SELECT COUNT(*) FROM speakers s WHERE s.lesson_id = l.id) AS speakers,
               m.duration_us, (SELECT ft.cache_path FROM feature_tracks ft WHERE ft.media_id = m.id AND ft.kind = 'pitch' LIMIT 1) AS features, r.spoken_text,
               j.id AS job_id, j.stage AS job_stage, j.progress AS job_progress, j.error AS job_error,
               -- In a conversation, only the learner's own lines are practised.
               (SELECT CASE WHEN mine > 0 THEN mine ELSE total END FROM (
                  SELECT COUNT(*) AS total,
                         COALESCE(SUM(CASE WHEN json_valid(s.detail_json)
                                           THEN (CASE WHEN json_extract(s.detail_json, '\$.kind') = 'turn'
                                                       AND json_extract(s.detail_json, '\$.me') = 1 THEN 1 ELSE 0 END)
                                           ELSE 0 END), 0) AS mine
                    FROM segments s
                   WHERE s.revision_id = l.active_revision_id AND s.type = 'sentence')) AS sentences,
               -- By sentence: takes made in a group of saved sentences count for their lesson.
               (SELECT COUNT(DISTINCT a.sentence_key) FROM attempts a
                 WHERE substr(a.sentence_key, 1, length(l.id) + 1) = l.id || '|') AS practised,
               (SELECT COUNT(DISTINCT a.sentence_key)
                  FROM attempts a JOIN segments s ON s.id = a.segment_id JOIN comparisons c ON c.attempt_id = a.id
                 WHERE substr(a.sentence_key, 1, length(l.id) + 1) = l.id || '|' AND s.type = 'sentence'
                   AND json_extract(c.metrics_json, '\$.cue') LIKE 'match.%') AS matched
        FROM lessons l
        LEFT JOIN revisions r ON r.id = l.active_revision_id
        LEFT JOIN media_items m ON m.id = r.media_id
        LEFT JOIN jobs j ON j.id = (SELECT j2.id FROM jobs j2 WHERE j2.lesson_id = l.id AND j2.operation = 'import'
                                    ORDER BY j2.updated_at DESC LIMIT 1)
        WHERE l.status != 'archived' AND l.source_type != 'group'
        ORDER BY COALESCE(l.last_opened_at, l.created_at) DESC
        ''',
      readsFrom: {db.lessons, db.speakers, db.revisions, db.mediaItems, db.featureTracks, db.jobs, db.segments, db.attempts, db.comparisons},
    )
    .map(
      (r) => LessonSummary(
        id: r.read<String>('id'),
        title: r.read<String>('title'),
        status: r.read<String>('status'),
        sourceType: r.read<String>('source_type'),
        conversation: r.read<String>('tags_json').contains('"Conversation"'),
        favorite: r.read<bool>('favorite'),
        createdAt: r.read<DateTime>('created_at'),
        lastOpenedAt: r.readNullable<DateTime>('last_opened_at'),
        lastPractisedAt: r.readNullable<DateTime>('last_practised'),
        speakers: r.read<int>('speakers'),
        durationUs: r.readNullable<int>('duration_us'),
        featuresPath: r.readNullable<String>('features'),
        text: r.readNullable<String>('spoken_text'),
        jobId: r.readNullable<String>('job_id'),
        jobStage: r.readNullable<String>('job_stage'),
        jobProgress: r.readNullable<double>('job_progress'),
        jobError: _error(r.readNullable<String>('job_error')),
        sentences: r.read<int>('sentences'),
        // A sentence edited away keeps its takes: never more than there are.
        practised: math.min(r.read<int>('practised'), r.read<int>('sentences')),
        matched: math.min(r.read<int>('matched'), r.read<int>('sentences')),
      ),
    );

/// The orders the Library can list lessons in.
enum LibrarySort {
  lastOpened('Last opened', 'the one you opened last first'),
  newest('Newest first', 'by the day it was made'),
  oldest('Oldest first', 'by the day it was made'),
  needsPractice('Needs practice', 'least of it practised first'),
  notLately('Not practised lately', 'longest since your last take first'),
  title('Title A–Z', 'by name');

  const LibrarySort(this.label, this.detail);
  final String label;
  final String detail;

  /// [lessons] in this order; they come most recently opened first, which
  /// breaks ties. Lessons that can't be practised yet go last when sorting
  /// for practice.
  List<LessonSummary> apply(List<LessonSummary> lessons) {
    final at = {for (final (i, l) in lessons.indexed) l.id: i};
    int cmp(LessonSummary a, LessonSummary b) {
      int byPractice() => (a.openable ? 0 : 1).compareTo(b.openable ? 0 : 1);
      final c = switch (this) {
        lastOpened => 0,
        newest => b.createdAt.compareTo(a.createdAt),
        oldest => a.createdAt.compareTo(b.createdAt),
        needsPractice => byPractice() != 0 ? byPractice() : a.progress.compareTo(b.progress),
        // Never practised: the longest since of all.
        notLately => byPractice() != 0
            ? byPractice()
            : (a.lastPractisedAt?.millisecondsSinceEpoch ?? -1).compareTo(b.lastPractisedAt?.millisecondsSinceEpoch ?? -1),
        title => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      };
      return c != 0 ? c : at[a.id]!.compareTo(at[b.id]!);
    }

    return [...lessons]..sort(cmp);
  }
}

WorkerException? _error(String? json) {
  if (json == null) return null;
  try {
    return WorkerException.fromJson((jsonDecode(json) as Map).cast<String, dynamic>());
  } catch (_) {
    return WorkerException('internal', json);
  }
}

/// A lesson's pitch contour boiled down for its cover: [points] values in
/// semitones (NaN = silence), spanning the whole recording.
final coverContourProvider = FutureProvider.family<Float32List?, String>((ref, featuresPath) async {
  final file = File(ref.watch(appPathsProvider).absolute(featuresPath));
  if (!await file.exists()) return null;
  final bytes = await file.readAsBytes();
  return compute(_contour, bytes);
});

Float32List _contour(Uint8List bytes, {int points = 96}) {
  final f = FeatureFile.parse(bytes);
  final out = Float32List(points)..fillRange(0, points, double.nan);
  if (f.length == 0) return out;
  final per = f.length / points;
  for (var i = 0; i < points; i++) {
    final a = (i * per).floor(), b = math.min(f.length, ((i + 1) * per).ceil());
    final vals = <double>[];
    for (var k = a; k < b; k++) {
      final st = f.semitones[k];
      if (!st.isNaN && f.confidence[k] > 0.5) vals.add(st);
    }
    if (vals.length >= math.max(1, (b - a) ~/ 4)) {
      vals.sort();
      out[i] = vals[vals.length ~/ 2];
    }
  }
  return out;
}
