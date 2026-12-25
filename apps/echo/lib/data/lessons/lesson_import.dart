import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:echo_native/echo_native.dart' show FeatureFile;
import 'package:uuid/uuid.dart';

import '../db/database.dart';
import 'conversation.dart';
import 'lesson_script.dart';

const _uuid = Uuid();

int _us(Object? seconds) => ((seconds as num) * 1e6).round();

/// Segments need end > start; unaligned words arrive zero-length.
(int, int) _span(Object? start, Object? end) {
  final a = _us(start);
  final b = math.max(_us(end), a + 1000);
  return (a, b);
}

/// Writes the worker's lesson.json (pipeline.py `segment` stage) into the
/// database as a new revision of [lessonId] and makes it the active one.
///
/// Segment tree: sentence -> group -> word -> syllable and phone. Returns the
/// revision id. Runs in one transaction: a failure leaves nothing behind.
Future<String> importLessonJson(
  EchoDatabase db, {
  required String lessonId,
  required String mediaId,
  required Map<String, dynamic> lesson,
  FeatureFile? features,
  String? featuresPath,
  String extractorVersion = 'echo-pitch-1',
  DateTime? now,
  LessonScript? script,
}) async {
  final created = (now ?? DateTime.now()).toUtc();
  final revisionId = _uuid.v4();
  final words = (lesson['words'] as List).cast<Map<String, dynamic>>();
  final sentences = (lesson['sentences'] as List).cast<Map<String, dynamic>>();
  final speakerDefs = (lesson['speakers'] as List).cast<Map<String, dynamic>>();

  await db.transaction(() async {
    // Speakers, with a pitch baseline from their own sentences when we have features.
    final speakerIds = <int, String>{};
    for (final s in speakerDefs) {
      final index = s['index'] as int;
      final id = _uuid.v4();
      speakerIds[index] = id;
      double? baseline;
      if (features != null) {
        final spans = [
          for (final sent in sentences)
            if (sent['speaker'] == index) (_us(sent['start']), _us(sent['end'])),
        ];
        baseline = _medianHz(features, spans);
      }
      await db
          .into(db.speakers)
          .insert(
            SpeakersCompanion.insert(
              id: id,
              lessonId: lessonId,
              label: s['label'] as String,
              baselineHz: Value(baseline),
              isSynthetic: Value(s['synthetic'] == true),
              voiceId: Value(s['voice'] as String?),
            ),
          );
    }

    await db
        .into(db.revisions)
        .insert(
          RevisionsCompanion.insert(
            id: revisionId,
            lessonId: lessonId,
            spokenText: Value(sentences.map((s) => s['text'] as String).join(' ')),
            originalText: Value(script?.toText()),
            voice: Value((lesson['script'] as Map?)?['voice'] as String?),
            mediaId: Value(mediaId),
            pipelineVersion: '${lesson['pipeline_version']}+${lesson['asr_model']}+${lesson['aligner']}',
            createdAt: created,
          ),
        );

    final rows = <SegmentsCompanion>[];
    var groupOrdinal = 0;
    for (var k = 0; k < sentences.length; k++) {
      final sent = sentences[k];
      final sentenceId = _uuid.v4();
      final speakerId = speakerIds[sent['speaker']];
      final (sa, sb) = _span(sent['start'], sent['end']);
      rows.add(
        SegmentsCompanion.insert(
          id: sentenceId,
          revisionId: revisionId,
          type: 'sentence',
          speakerId: Value(speakerId),
          ordinal: k,
          startUs: sa,
          endUs: sb,
          segmentText: Value(sent['text'] as String),
          confidence: Value((sent['speaker_confidence'] as num?)?.toDouble()),
          uncertain: Value(sent['needs_review'] == true),
          // A script lesson's sentence: which idiom it belongs to (SentenceNote),
          // or whose line it is in a conversation (TurnNote).
          detailJson: Value(_note(sent['note'], script, sent['text'] as String?)),
        ),
      );
      for (final g in (sent['groups'] as List).cast<Map<String, dynamic>>()) {
        final groupId = _uuid.v4();
        final range = (g['words'] as List).cast<int>();
        final groupWords = words.sublist(range[0], range[1]);
        final (ga, gb) = _span(g['start'], g['end']);
        rows.add(
          SegmentsCompanion.insert(
            id: groupId,
            revisionId: revisionId,
            parentId: Value(sentenceId),
            type: 'group',
            speakerId: Value(speakerId),
            ordinal: groupOrdinal++,
            startUs: ga,
            endUs: gb,
            segmentText: Value(groupWords.map((w) => w['text'] as String).join(' ')),
            uncertain: Value(groupWords.any((w) => w['uncertain'] == true)),
          ),
        );
        for (var i = range[0]; i < range[1]; i++) {
          final w = words[i];
          final wordId = _uuid.v4();
          final (wa, wb) = _span(w['start'], w['end']);
          rows.add(
            SegmentsCompanion.insert(
              id: wordId,
              revisionId: revisionId,
              parentId: Value(groupId),
              type: 'word',
              speakerId: Value(speakerId),
              ordinal: i,
              startUs: wa,
              endUs: wb,
              segmentText: Value(w['text'] as String),
              confidence: Value((w['asr_probability'] as num?)?.toDouble()),
              uncertain: Value(w['uncertain'] == true),
              detailJson: Value(jsonEncode({'asr': w['asr_probability'], 'align': w['align_score'], 'known': w['known'], 'aligned': w['aligned']})),
            ),
          );
          final syllables = (w['syllables'] as List).cast<Map<String, dynamic>>();
          for (var j = 0; j < syllables.length; j++) {
            final syl = syllables[j];
            final (ya, yb) = _span(syl['start'], syl['end']);
            rows.add(
              SegmentsCompanion.insert(
                id: _uuid.v4(),
                revisionId: revisionId,
                parentId: Value(wordId),
                type: 'syllable',
                ordinal: j,
                startUs: ya,
                endUs: yb,
                segmentText: Value(syl['phones'] as String),
                dictStress: Value(syl['stress'] as int),
              ),
            );
          }
          final phones = (w['phones'] as List).cast<Map<String, dynamic>>();
          for (var j = 0; j < phones.length; j++) {
            final ph = phones[j];
            final (pa, pb) = _span(ph['start'], ph['end']);
            rows.add(
              SegmentsCompanion.insert(id: _uuid.v4(), revisionId: revisionId, parentId: Value(wordId), type: 'phone', ordinal: j, startUs: pa, endUs: pb, segmentText: Value(ph['phone'] as String)),
            );
          }
        }
      }
    }
    await db.batch((b) => b.insertAll(db.segments, rows));

    if (features != null && featuresPath != null) {
      // One track per media: the same file imported again reuses it.
      await (db.delete(db.featureTracks)..where((f) => f.mediaId.equals(mediaId) & f.kind.equals('pitch'))).go();
      await db
          .into(db.featureTracks)
          .insert(
            FeatureTracksCompanion.insert(
              id: _uuid.v4(),
              mediaId: mediaId,
              kind: 'pitch',
              extractorVersion: extractorVersion,
              hopUs: features.hopUs,
              baselineHz: Value(features.medianHz > 0 ? features.medianHz : null),
              cachePath: featuresPath,
            ),
            mode: InsertMode.insertOrReplace,
          );
    }

    await (db.update(
      db.lessons,
    )..where((l) => l.id.equals(lessonId))).write(LessonsCompanion(activeRevisionId: Value(revisionId), status: Value(lesson['needs_review'] == true ? 'needs_review' : 'ready')));
  });
  return revisionId;
}

/// The sentence's note as kept: a conversation line also lists the idioms it uses.
/// A sentence of a long turn lists the idioms in that sentence.
String? _note(Object? note, LessonScript? script, String? text) {
  if (note == null) return null;
  final turn = TurnNote.fromJson(note);
  if (turn == null || script is! Conversation || turn.turn >= script.turns.length) return jsonEncode(note);
  final idioms = script.idiomsIn(turn.parts > 1 && text != null ? text : script.turns[turn.turn].text);
  return jsonEncode(TurnNote(turn: turn.turn, speaker: turn.speaker, name: turn.name, me: turn.me, idioms: idioms, part: turn.part, parts: turn.parts).toJson());
}

double? _medianHz(FeatureFile f, List<(int, int)> spans) {
  if (f.hopUs <= 0) return null;
  final voiced = <double>[];
  for (final (a, b) in spans) {
    final i0 = math.max(0, a ~/ f.hopUs), i1 = math.min(f.length, b ~/ f.hopUs + 1);
    for (var i = i0; i < i1; i++) {
      if (f.hz[i] > 0) voiced.add(f.hz[i]);
    }
  }
  if (voiced.length < 20) return null;
  voiced.sort();
  return voiced[voiced.length ~/ 2];
}
