import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:echo/data/db/database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('a v1 database gains segments.uncertain and detail_json', () async {
    final dir = Directory.systemTemp.createTempSync('echo_migrate_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'echo.sqlite'));

    // Create the current schema, then roll it back to what v1 looked like.
    final fresh = EchoDatabase(NativeDatabase(file));
    await fresh.customSelect('SELECT 1').get();
    await fresh.close();
    final raw = sqlite3.open(file.path);
    raw.execute('DROP INDEX idx_segments_parent');
    raw.execute('ALTER TABLE segments DROP COLUMN uncertain');
    raw.execute('ALTER TABLE segments DROP COLUMN detail_json');
    _dropV4(raw);
    raw.execute('PRAGMA user_version = 1');
    raw.close();

    final db = EchoDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final now = DateTime.utc(2026, 12, 17);
    await db.into(db.lessons).insert(LessonsCompanion.insert(id: 'l', title: 't', sourceType: 'audio', createdAt: now));
    await db.into(db.revisions).insert(RevisionsCompanion.insert(id: 'r', lessonId: 'l', pipelineVersion: 'p', createdAt: now));
    await db.into(db.segments).insert(SegmentsCompanion.insert(
          id: 's', revisionId: 'r', type: 'word', ordinal: 0, startUs: 0, endUs: 10,
          uncertain: const Value(true), detailJson: const Value('{"asr":0.4}'),
        ));
    final s = await db.select(db.segments).getSingle();
    expect(s.uncertain, isTrue);
    expect(s.detailJson, '{"asr":0.4}');
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 4);
    final index = await db.customSelect("SELECT name FROM sqlite_master WHERE name = 'idx_segments_parent'").get();
    expect(index, hasLength(1));
  });

  test('a v2 database keeps one feature track per file', () async {
    final dir = Directory.systemTemp.createTempSync('echo_migrate_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'echo.sqlite'));
    final fresh = EchoDatabase(NativeDatabase(file));
    final now = DateTime.utc(2026, 12, 17);
    await fresh.into(fresh.mediaItems).insert(MediaItemsCompanion.insert(
          id: 'm', relativePath: 'media/m.mka', checksum: 'm', durationUs: 1, channels: 1, sampleRate: 16000, origin: 'import', createdAt: now,
        ));
    await fresh.close();

    // v2 had no unique index, and re-imports added a track each.
    final raw = sqlite3.open(file.path);
    raw.execute('DROP INDEX idx_feature_tracks_media');
    for (final id in ['a', 'b', 'c', 'd']) {
      raw.execute("INSERT INTO feature_tracks (id, media_id, kind, extractor_version, hop_us, cache_path) VALUES ('$id', 'm', 'pitch', 'x', 10000, 'features/m.ecft')");
    }
    _dropV4(raw);
    raw.execute('PRAGMA user_version = 2');
    raw.close();

    final db = EchoDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect((await db.select(db.featureTracks).get()).map((t) => t.id), ['d'], reason: 'the newest kept');
    expect(
      () => db.into(db.featureTracks).insert(FeatureTracksCompanion.insert(
            id: 'e', mediaId: 'm', kind: 'pitch', extractorVersion: 'x', hopUs: 10000, cachePath: 'features/m.ecft',
          )),
      throwsA(isA<SqliteException>()),
      reason: 'a second track for the same file is refused',
    );
  });

  test('a v3 database gains sentence groups', () async {
    final dir = Directory.systemTemp.createTempSync('echo_migrate_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'echo.sqlite'));
    final fresh = EchoDatabase(NativeDatabase(file));
    await fresh.customSelect('SELECT 1').get();
    await fresh.close();
    final raw = sqlite3.open(file.path);
    _dropV4(raw);
    raw.execute('PRAGMA user_version = 3');
    raw.close();

    final db = EchoDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final now = DateTime.utc(2026, 12, 21);
    await db.into(db.lessons).insert(LessonsCompanion.insert(id: 'l', title: 't', sourceType: 'audio', createdAt: now));
    await db.into(db.sentenceGroups).insert(SentenceGroupsCompanion.insert(id: 'g', name: 'Idioms', createdAt: now));
    await db.into(db.savedSentences).insert(SavedSentencesCompanion.insert(
          id: 's', groupId: 'g', lessonId: 'l', segmentId: 'x', sentenceText: 'Hello.', createdAt: now,
        ));
    // Deleting the lesson takes its saved sentences with it.
    await db.delete(db.lessons).go();
    expect(await db.select(db.savedSentences).get(), isEmpty);
    expect((await db.select(db.sentenceGroups).getSingle()).name, 'Idioms');
  });
}

/// Back to before v4: no sentence groups.
void _dropV4(Database raw) {
  raw.execute('DROP INDEX IF EXISTS idx_saved_sentences');
  raw.execute('DROP TABLE saved_sentences');
  raw.execute('DROP TABLE sentence_groups');
}
