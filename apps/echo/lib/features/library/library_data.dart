import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:echo_native/echo_native.dart' show FeatureFile;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/app_paths.dart';
import '../../data/database_provider.dart';
import '../../platform/worker/worker_client.dart';

/// Everything a Library card shows, from one query.
@immutable
class LessonSummary {
  const LessonSummary({
    required this.id,
    required this.title,
    required this.status,
    required this.sourceType,
    required this.favorite,
    required this.createdAt,
    required this.speakers,
    this.durationUs,
    this.featuresPath,
    this.text,
    this.jobId,
    this.jobStage,
    this.jobProgress,
    this.jobError,
  });

  final String id;
  final String title;

  /// preparing | needs_review | ready | failed | archived
  final String status;
  final String sourceType;
  final bool favorite;
  final DateTime createdAt;
  final int speakers;
  final int? durationUs;
  final String? featuresPath;
  final String? text;
  final String? jobId;
  final String? jobStage;
  final double? jobProgress;
  final WorkerException? jobError;

  bool get preparing => status == 'preparing';
  bool get failed => status == 'failed';
  bool get needsReview => status == 'needs_review';
  bool get openable => status == 'ready' || status == 'needs_review';

  bool matches(String query) {
    if (query.trim().isEmpty) return true;
    final q = query.toLowerCase().trim();
    return title.toLowerCase().contains(q) || (text?.toLowerCase().contains(q) ?? false);
  }
}

final lessonSummariesProvider = StreamProvider<List<LessonSummary>>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .customSelect(
        '''
        SELECT l.id, l.title, l.status, l.source_type, l.favorite, l.created_at,
               (SELECT COUNT(*) FROM speakers s WHERE s.lesson_id = l.id) AS speakers,
               m.duration_us, ft.cache_path AS features, r.spoken_text,
               j.id AS job_id, j.stage AS job_stage, j.progress AS job_progress, j.error AS job_error
        FROM lessons l
        LEFT JOIN revisions r ON r.id = l.active_revision_id
        LEFT JOIN media_items m ON m.id = r.media_id
        LEFT JOIN feature_tracks ft ON ft.media_id = m.id AND ft.kind = 'pitch'
        LEFT JOIN jobs j ON j.lesson_id = l.id AND j.operation = 'import'
        WHERE l.status != 'archived'
        ORDER BY COALESCE(l.last_opened_at, l.created_at) DESC
        ''',
        readsFrom: {db.lessons, db.speakers, db.revisions, db.mediaItems, db.featureTracks, db.jobs},
      )
      .watch()
      .map((rows) => [
            for (final r in rows)
              LessonSummary(
                id: r.read<String>('id'),
                title: r.read<String>('title'),
                status: r.read<String>('status'),
                sourceType: r.read<String>('source_type'),
                favorite: r.read<bool>('favorite'),
                createdAt: r.read<DateTime>('created_at'),
                speakers: r.read<int>('speakers'),
                durationUs: r.readNullable<int>('duration_us'),
                featuresPath: r.readNullable<String>('features'),
                text: r.readNullable<String>('spoken_text'),
                jobId: r.readNullable<String>('job_id'),
                jobStage: r.readNullable<String>('job_stage'),
                jobProgress: r.readNullable<double>('job_progress'),
                jobError: _error(r.readNullable<String>('job_error')),
              ),
          ]);
});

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
