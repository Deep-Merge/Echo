// A lesson as the phone needs it: its rows (lesson, speakers, the active
// revision and its segments, the media item, the pitch track, the import job)
// and two files, the job's audio.wav and the pitch-track file. The PC builds
// it ([packLesson]); the phone stores it in its own database ([applyPack]).
//
// Rows travel as drift's JSON. Relative paths stay relative: the phone keeps
// the files at the same place under its own Echo folder.

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../data/app_paths.dart';
import '../data/db/database.dart';

const packFormat = 1;

/// The two files of a lesson, by name in the link API.
enum PackFile { audio, pitch }

class LessonPack {
  LessonPack(this.json);
  final Map<String, dynamic> json;

  String get lessonId => (json['lesson'] as Map)['id'] as String;
  String get revisionId => (json['revision'] as Map)['id'] as String;
  String get title => (json['lesson'] as Map)['title'] as String;
  String get jobId => (json['job'] as Map)['id'] as String;
  String get pitchPath => (json['featureTrack'] as Map)['cachePath'] as String;

  int bytesOf(PackFile f) => ((json['files'] as Map)[f.name] as Map)['bytes'] as int;

  /// Where [f] lives, relative to the Echo folder.
  String relativePathOf(PackFile f) => switch (f) {
    PackFile.audio => 'jobs/$jobId/audio.wav',
    PackFile.pitch => pitchPath,
  };
}

/// The lesson's files on this machine, or null when it can't be packed (not
/// ready, or its audio or pitch analysis is missing).
Future<(LessonPack, Map<PackFile, File>)?> packLesson(EchoDatabase db, AppPaths paths, String lessonId) async {
  final lesson = await (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).getSingleOrNull();
  final revisionId = lesson?.activeRevisionId;
  if (lesson == null || revisionId == null) return null;
  final revision = await (db.select(db.revisions)..where((r) => r.id.equals(revisionId))).getSingle();
  final job =
      await (db.select(db.jobs)
            ..where((j) => j.lessonId.equals(lessonId) & j.operation.equals('import'))
            ..limit(1))
          .getSingleOrNull();
  final mediaId = revision.mediaId;
  if (job == null || mediaId == null) return null;
  final media = await (db.select(db.mediaItems)..where((m) => m.id.equals(mediaId))).getSingleOrNull();
  final track =
      await (db.select(db.featureTracks)
            ..where((f) => f.mediaId.equals(mediaId) & f.kind.equals('pitch'))
            ..limit(1))
          .getSingleOrNull();
  if (media == null || track == null) return null;
  final files = {PackFile.audio: File(p.join(paths.jobDir(job.id).path, 'audio.wav')), PackFile.pitch: File(paths.absolute(track.cachePath))};
  for (final f in files.values) {
    if (!f.existsSync()) return null;
  }
  final speakers = await (db.select(db.speakers)..where((s) => s.lessonId.equals(lessonId))).get();
  final segments = await (db.select(db.segments)..where((s) => s.revisionId.equals(revisionId))).get();
  return (
    LessonPack({
      'format': packFormat,
      'lesson': lesson.toJson(),
      'speakers': [for (final s in speakers) s.toJson()],
      'revision': revision.toJson(),
      'segments': [for (final s in segments) s.toJson()],
      'media': media.toJson(),
      'featureTrack': track.toJson(),
      'job': job.toJson(),
      'files': {
        for (final e in files.entries) e.key.name: {'bytes': e.value.lengthSync()},
      },
    }),
    files,
  );
}

/// Stores [pack]'s rows on this device. The files must already be in place.
/// What the phone owns stays: where you left off, favourite, last opened,
/// and your attempts (segments are updated in place, never deleted and
/// re-added, so attempts that point at them survive).
Future<void> applyPack(EchoDatabase db, LessonPack pack) async {
  final j = pack.json;
  if (j['format'] != packFormat) throw const FormatException('This lesson comes from a different version of Echo.');
  final lesson = Lesson.fromJson((j['lesson'] as Map).cast());
  final revision = Revision.fromJson((j['revision'] as Map).cast());
  final media = MediaItem.fromJson((j['media'] as Map).cast());
  final track = FeatureTrack.fromJson((j['featureTrack'] as Map).cast());
  final job = Job.fromJson((j['job'] as Map).cast());
  final speakers = [for (final s in j['speakers'] as List) Speaker.fromJson((s as Map).cast())];
  final segments = [for (final s in j['segments'] as List) Segment.fromJson((s as Map).cast())];

  await db.transaction(() async {
    final mine = await (db.select(db.lessons)..where((l) => l.id.equals(lesson.id))).getSingleOrNull();
    await db
        .into(db.lessons)
        .insertOnConflictUpdate(
          lesson.copyWith(activeRevisionId: const Value(null), favorite: mine?.favorite ?? false, lastPositionJson: Value(mine?.lastPositionJson), lastOpenedAt: Value(mine?.lastOpenedAt)),
        );
    for (final s in speakers) {
      await db.into(db.speakers).insertOnConflictUpdate(s);
    }
    await db.into(db.mediaItems).insertOnConflictUpdate(media);
    await db.into(db.revisions).insertOnConflictUpdate(revision);
    final keep = {for (final s in segments) s.id};
    final old = await (db.select(db.segments)..where((s) => s.revisionId.equals(revision.id))).get();
    for (final s in old) {
      if (!keep.contains(s.id)) await (db.delete(db.segments)..where((x) => x.id.equals(s.id))).go();
    }
    for (final s in segments) {
      await db.into(db.segments).insertOnConflictUpdate(s);
    }
    await (db.delete(db.featureTracks)..where((f) => f.mediaId.equals(track.mediaId) & f.kind.equals(track.kind))).go();
    await db.into(db.featureTracks).insert(track);
    await db.into(db.jobs).insertOnConflictUpdate(job);
    await (db.update(db.lessons)..where((l) => l.id.equals(lesson.id))).write(LessonsCompanion(activeRevisionId: Value(revision.id)));
  });
}
