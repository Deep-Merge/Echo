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
    expect(version.data.values.single, 2);
    final index = await db.customSelect("SELECT name FROM sqlite_master WHERE name = 'idx_segments_parent'").get();
    expect(index, hasLength(1));
  });
}
