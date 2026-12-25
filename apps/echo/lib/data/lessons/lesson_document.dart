import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../db/database.dart';

const _uuid = Uuid();

/// A syllable or phone inside a word.
@immutable
class TimedPart {
  const TimedPart(this.text, this.startUs, this.endUs, {this.stress});
  final String text;
  final int startUs;
  final int endUs;
  final int? stress;
}

@immutable
class EditWord {
  const EditWord({required this.text, required this.startUs, required this.endUs, this.confidence, this.uncertain = false, this.detail = const {}, this.syllables = const [], this.phones = const []});

  final String text;
  final int startUs;
  final int endUs;
  final double? confidence;
  final bool uncertain;
  final Map<String, dynamic> detail;
  final List<TimedPart> syllables;
  final List<TimedPart> phones;

  EditWord copyWith({int? startUs, int? endUs, bool? uncertain}) {
    final a = startUs ?? this.startUs, b = endUs ?? this.endUs;
    List<TimedPart> clip(List<TimedPart> parts) => [
      for (final p in parts)
        if (p.endUs > a && p.startUs < b) TimedPart(p.text, math.max(a, p.startUs), math.min(b, p.endUs), stress: p.stress),
    ];
    final retimed = startUs != null || endUs != null;
    return EditWord(
      text: text,
      startUs: a,
      endUs: b,
      confidence: confidence,
      uncertain: uncertain ?? this.uncertain,
      detail: detail,
      syllables: retimed ? clip(syllables) : syllables,
      phones: retimed ? clip(phones) : phones,
    );
  }

  /// From one word of the worker's `align.range` / lesson.json output.
  factory EditWord.fromWorker(Map<String, dynamic> w) {
    int us(Object? s) => ((s as num) * 1e6).round();
    return EditWord(
      text: w['text'] as String,
      startUs: us(w['start']),
      endUs: math.max(us(w['end']), us(w['start']) + 1000),
      confidence: (w['asr_probability'] as num?)?.toDouble(),
      uncertain: w['uncertain'] == true,
      detail: {'asr': w['asr_probability'], 'align': w['align_score'], 'known': w['known'], 'aligned': w['aligned']},
      syllables: [for (final s in (w['syllables'] as List? ?? const []).cast<Map<String, dynamic>>()) TimedPart(s['phones'] as String, us(s['start']), us(s['end']), stress: s['stress'] as int?)],
      phones: [for (final p in (w['phones'] as List? ?? const []).cast<Map<String, dynamic>>()) TimedPart(p['phone'] as String, us(p['start']), us(p['end']))],
    );
  }
}

/// A sentence: thought groups of words, spoken by one speaker.
@immutable
class EditSentence {
  EditSentence({required this.groups, this.speakerId, this.speakerConfidence, this.pendingText, this.detailJson}) : assert(groups.isNotEmpty && groups.every((g) => g.isNotEmpty));

  final List<List<EditWord>> groups;
  final String? speakerId;
  final double? speakerConfidence;

  /// Set when the learner retyped the sentence. The words are re-timed
  /// against the audio when the lesson is saved.
  final String? pendingText;

  /// The sentence row's own detail, kept as it was: in an idiom lesson, which
  /// idiom the sentence belongs to (a SentenceNote).
  final String? detailJson;

  List<EditWord> get words => [for (final g in groups) ...g];
  int get startUs => groups.first.first.startUs;
  int get endUs => groups.last.last.endUs;
  String get wordText => words.map((w) => w.text).join(' ');
  String get text => pendingText ?? wordText;
  bool get uncertain => pendingText == null && words.any((w) => w.uncertain);

  EditSentence copyWith({List<List<EditWord>>? groups, String? speakerId, Object? pendingText = _keep}) => EditSentence(
    groups: groups ?? this.groups,
    speakerId: speakerId ?? this.speakerId,
    speakerConfidence: speakerConfidence,
    pendingText: identical(pendingText, _keep) ? this.pendingText : pendingText as String?,
    detailJson: detailJson,
  );
}

const _keep = Object();

/// The editable form of one lesson revision. Every edit returns a new
/// document, so undo is a stack of documents.
@immutable
class LessonDocument {
  const LessonDocument({required this.sentences, this.speakerLabels = const {}});

  final List<EditSentence> sentences;

  /// Speaker id -> label, in order of first appearance.
  final Map<String, String> speakerLabels;

  int get uncertainCount => sentences.fold(0, (n, s) => n + (s.pendingText == null ? s.words.where((w) => w.uncertain).length : 0));
  bool get hasPendingText => sentences.any((s) => s.pendingText != null);
  String get spokenText => sentences.map((s) => s.text).join(' ');

  LessonDocument _with(List<EditSentence> sentences, {Map<String, String>? labels}) => LessonDocument(sentences: List.unmodifiable(sentences), speakerLabels: labels ?? speakerLabels);

  LessonDocument _replace(int s, EditSentence sentence) => _with([...sentences]..[s] = sentence);

  /// Splits group [g] of sentence [s] before word [at].
  LessonDocument splitGroup(int s, int g, int at) {
    final group = sentences[s].groups[g];
    if (at <= 0 || at >= group.length) return this;
    final groups = [...sentences[s].groups]..replaceRange(g, g + 1, [group.sublist(0, at), group.sublist(at)]);
    return _replace(s, sentences[s].copyWith(groups: groups));
  }

  /// Joins group [g] with the next one; at a sentence's last group this joins
  /// the next sentence too, as one group.
  LessonDocument mergeWithNext(int s, int g) {
    final sent = sentences[s];
    if (g + 1 < sent.groups.length) {
      final groups = [...sent.groups]
        ..replaceRange(g, g + 2, [
          [...sent.groups[g], ...sent.groups[g + 1]],
        ]);
      return _replace(s, sent.copyWith(groups: groups));
    }
    if (s + 1 >= sentences.length || sent.pendingText != null || sentences[s + 1].pendingText != null) return this;
    final next = sentences[s + 1];
    final groups = [
      ...sent.groups.take(sent.groups.length - 1),
      [...sent.groups.last, ...next.groups.first],
      ...next.groups.skip(1),
    ];
    return _with([...sentences]..replaceRange(s, s + 2, [sent.copyWith(groups: groups)]));
  }

  /// Moves the boundary between group [g] and [g]+1 so group [g] holds [count] words.
  LessonDocument moveBoundary(int s, int g, int count) {
    final sent = sentences[s];
    if (g + 1 >= sent.groups.length) return this;
    final both = [...sent.groups[g], ...sent.groups[g + 1]];
    if (count <= 0 || count >= both.length || count == sent.groups[g].length) return this;
    final groups = [...sent.groups]..replaceRange(g, g + 2, [both.sublist(0, count), both.sublist(count)]);
    return _replace(s, sent.copyWith(groups: groups));
  }

  /// Starts a new sentence at group [g] of sentence [s].
  LessonDocument splitSentence(int s, int g) {
    final sent = sentences[s];
    if (g <= 0 || g >= sent.groups.length || sent.pendingText != null) return this;
    return _with([...sentences]..replaceRange(s, s + 1, [sent.copyWith(groups: sent.groups.sublist(0, g)), sent.copyWith(groups: sent.groups.sublist(g))]));
  }

  /// Appends sentence [s]+1 to [s], keeping its groups.
  LessonDocument joinSentences(int s) {
    if (s + 1 >= sentences.length) return this;
    final a = sentences[s], b = sentences[s + 1];
    if (a.pendingText != null || b.pendingText != null) return this;
    return _with(
      [...sentences]..replaceRange(s, s + 2, [
        a.copyWith(groups: [...a.groups, ...b.groups]),
      ]),
    );
  }

  /// Moves the start of sentence [s] to [tUs]: words that end before it are
  /// dropped, the first remaining word is clipped. Never crosses the
  /// previous sentence.
  LessonDocument trimStart(int s, int tUs) {
    final sent = sentences[s];
    final floor = s > 0 ? sentences[s - 1].endUs : 0;
    final t = math.max(tUs, floor);
    final keep = <List<EditWord>>[];
    for (final g in sent.groups) {
      final words = <EditWord>[];
      for (final w in g) {
        if (w.endUs <= t + 20000) continue; // nothing meaningful left of it
        words.add(w.startUs < t ? w.copyWith(startUs: t) : w);
      }
      if (words.isNotEmpty) keep.add(words);
    }
    if (keep.isEmpty) return this;
    final extended = t < sent.startUs
        ? [
            [keep.first.first.copyWith(startUs: t), ...keep.first.skip(1)],
            ...keep.skip(1),
          ]
        : keep;
    return _replace(s, sent.copyWith(groups: extended));
  }

  /// Mirror of [trimStart] for the end of sentence [s].
  LessonDocument trimEnd(int s, int tUs, {int? mediaEndUs}) {
    final sent = sentences[s];
    final ceiling = s + 1 < sentences.length ? sentences[s + 1].startUs : (mediaEndUs ?? 1 << 62);
    final t = math.min(tUs, ceiling);
    final keep = <List<EditWord>>[];
    for (final g in sent.groups) {
      final words = <EditWord>[];
      for (final w in g) {
        if (w.startUs >= t - 20000) continue;
        words.add(w.endUs > t ? w.copyWith(endUs: t) : w);
      }
      if (words.isNotEmpty) keep.add(words);
    }
    if (keep.isEmpty) return this;
    final last = keep.last;
    final extended = t > sent.endUs
        ? [
            ...keep.take(keep.length - 1),
            [...last.take(last.length - 1), last.last.copyWith(endUs: t)],
          ]
        : keep;
    return _replace(s, sent.copyWith(groups: extended));
  }

  /// Removes one word; empty groups and sentences go with it.
  LessonDocument removeWord(int s, int g, int w) {
    final sent = sentences[s];
    if (sent.pendingText != null) return this;
    final groups = [
      for (final x in sent.groups) [...x],
    ];
    groups[g].removeAt(w);
    groups.removeWhere((x) => x.isEmpty);
    if (groups.isEmpty) return removeSentence(s);
    return _replace(s, sent.copyWith(groups: groups));
  }

  LessonDocument removeSentence(int s) => sentences.length <= 1 ? this : _with([...sentences]..removeAt(s));

  /// Sets what sentence [s] says; it is re-timed on save.
  LessonDocument retype(int s, String text) {
    final clean = text.trim().replaceAll(RegExp(r'\s+'), ' ');
    final sent = sentences[s];
    if (clean.isEmpty) return this;
    return _replace(s, sent.copyWith(pendingText: clean == sent.wordText ? null : clean));
  }

  LessonDocument setSpeaker(int s, String speakerId) => _replace(s, sentences[s].copyWith(speakerId: speakerId));

  LessonDocument renameSpeaker(String speakerId, String label) => _with(sentences, labels: {...speakerLabels, speakerId: label});

  /// The learner confirmed a flagged word.
  LessonDocument markChecked(int s, int g, int w) {
    final sent = sentences[s];
    final groups = [
      for (final x in sent.groups) [...x],
    ];
    groups[g][w] = groups[g][w].copyWith(uncertain: false);
    return _replace(s, sent.copyWith(groups: groups));
  }

  LessonDocument markAllChecked() => _with([
    for (final s in sentences)
      s.copyWith(
        groups: [
          for (final g in s.groups) [for (final w in g) w.uncertain ? w.copyWith(uncertain: false) : w],
        ],
      ),
  ]);

  /// Replaces sentence [s]'s words with freshly aligned ones (from the
  /// worker), keeping the old thought-group boundaries where they fall.
  LessonDocument withRealigned(int s, List<EditWord> words) {
    final sent = sentences[s];
    if (words.isEmpty) return this;
    final cuts = [for (final g in sent.groups.skip(1)) g.first.startUs];
    final groups = <List<EditWord>>[[]];
    var c = 0;
    for (final w in words) {
      final mid = (w.startUs + w.endUs) ~/ 2;
      while (c < cuts.length && mid >= cuts[c]) {
        c++;
        if (groups.last.isNotEmpty) groups.add([]);
      }
      groups.last.add(w);
    }
    groups.removeWhere((g) => g.isEmpty);
    return _replace(s, EditSentence(groups: groups, speakerId: sent.speakerId, speakerConfidence: sent.speakerConfidence, detailJson: sent.detailJson));
  }

  /// Locates a word by time inside sentence [s]: (group, word) or null.
  (int, int)? wordAt(int s, int tUs) {
    final sent = sentences[s];
    for (var g = 0; g < sent.groups.length; g++) {
      for (var w = 0; w < sent.groups[g].length; w++) {
        final word = sent.groups[g][w];
        if (tUs >= word.startUs && tUs < word.endUs) return (g, w);
      }
    }
    return null;
  }
}

// ---------------------------------------------------------------- database

/// Loads [revisionId] into an editable document.
Future<LessonDocument> loadLessonDocument(EchoDatabase db, String revisionId) async {
  final revision = await (db.select(db.revisions)..where((r) => r.id.equals(revisionId))).getSingle();
  final speakers = await (db.select(db.speakers)..where((s) => s.lessonId.equals(revision.lessonId))).get();
  final rows = await (db.select(db.segments)..where((s) => s.revisionId.equals(revisionId))).get();
  final children = <String?, List<Segment>>{};
  for (final r in rows) {
    (children[r.parentId] ??= []).add(r);
  }
  for (final list in children.values) {
    list.sort((a, b) => a.ordinal.compareTo(b.ordinal));
  }
  List<Segment> kids(String id, String type) => [
    for (final c in children[id] ?? const <Segment>[])
      if (c.type == type) c,
  ];

  EditWord word(Segment w) {
    final detail = w.detailJson == null ? <String, dynamic>{} : (jsonDecode(w.detailJson!) as Map).cast<String, dynamic>();
    return EditWord(
      text: w.segmentText,
      startUs: w.startUs,
      endUs: w.endUs,
      confidence: w.confidence,
      uncertain: w.uncertain,
      detail: detail,
      syllables: [for (final y in kids(w.id, 'syllable')) TimedPart(y.segmentText, y.startUs, y.endUs, stress: y.dictStress)],
      phones: [for (final p in kids(w.id, 'phone')) TimedPart(p.segmentText, p.startUs, p.endUs)],
    );
  }

  final sentenceRows = [
    for (final r in children[null] ?? const <Segment>[])
      if (r.type == 'sentence') r,
  ];
  final sentences = <EditSentence>[];
  for (final s in sentenceRows) {
    final groups = [
      for (final g in kids(s.id, 'group'))
        if (kids(g.id, 'word').isNotEmpty) [for (final w in kids(g.id, 'word')) word(w)],
    ];
    if (groups.isEmpty) continue;
    sentences.add(EditSentence(groups: groups, speakerId: s.speakerId, speakerConfidence: s.confidence, detailJson: s.detailJson));
  }
  final used = sentences.map((s) => s.speakerId).toSet();
  return LessonDocument(
    sentences: List.unmodifiable(sentences),
    speakerLabels: {
      for (final sp in speakers)
        if (used.contains(sp.id)) sp.id: sp.label,
    },
  );
}

/// Saves [doc] as a new revision of [lessonId], based on [baseRevisionId]
/// (same media), and makes it active. Earlier revisions stay for history.
/// Sentences with pending text must be re-timed before saving.
Future<String> saveLessonDocument(EchoDatabase db, {required String lessonId, required String baseRevisionId, required LessonDocument doc, DateTime? now}) async {
  if (doc.hasPendingText) throw StateError('Re-time retyped sentences before saving.');
  final base = await (db.select(db.revisions)..where((r) => r.id.equals(baseRevisionId))).getSingle();
  final revisionId = _uuid.v4();
  await db.transaction(() async {
    for (final e in doc.speakerLabels.entries) {
      await (db.update(db.speakers)..where((s) => s.id.equals(e.key))).write(SpeakersCompanion(label: Value(e.value)));
    }
    await db
        .into(db.revisions)
        .insert(
          RevisionsCompanion.insert(
            id: revisionId,
            lessonId: lessonId,
            originalText: Value(base.originalText),
            spokenText: Value(doc.spokenText),
            mediaId: Value(base.mediaId),
            voice: Value(base.voice),
            pipelineVersion: base.pipelineVersion.endsWith('+edit') ? base.pipelineVersion : '${base.pipelineVersion}+edit',
            createdAt: (now ?? DateTime.now()).toUtc(),
          ),
        );
    await db.batch((b) => b.insertAll(db.segments, documentRows(doc, revisionId)));
    await (db.update(db.lessons)..where((l) => l.id.equals(lessonId))).write(LessonsCompanion(activeRevisionId: Value(revisionId), status: Value(doc.uncertainCount > 0 ? 'needs_review' : 'ready')));
  });
  return revisionId;
}

/// The segment rows for [doc] under [revisionId]: sentence -> group -> word
/// -> syllable and phone, as importLessonJson writes them.
List<SegmentsCompanion> documentRows(LessonDocument doc, String revisionId) {
  final rows = <SegmentsCompanion>[];
  var groupOrdinal = 0, wordOrdinal = 0;
  for (var k = 0; k < doc.sentences.length; k++) {
    final s = doc.sentences[k];
    final sentenceId = _uuid.v4();
    rows.add(
      SegmentsCompanion.insert(
        id: sentenceId,
        revisionId: revisionId,
        type: 'sentence',
        speakerId: Value(s.speakerId),
        ordinal: k,
        startUs: s.startUs,
        endUs: math.max(s.endUs, s.startUs + 1000),
        segmentText: Value(s.text),
        confidence: Value(s.speakerConfidence),
        uncertain: Value(s.uncertain),
        detailJson: Value(s.detailJson),
      ),
    );
    for (final g in s.groups) {
      final groupId = _uuid.v4();
      rows.add(
        SegmentsCompanion.insert(
          id: groupId,
          revisionId: revisionId,
          parentId: Value(sentenceId),
          type: 'group',
          speakerId: Value(s.speakerId),
          ordinal: groupOrdinal++,
          startUs: g.first.startUs,
          endUs: math.max(g.last.endUs, g.first.startUs + 1000),
          segmentText: Value(g.map((w) => w.text).join(' ')),
          uncertain: Value(g.any((w) => w.uncertain)),
        ),
      );
      for (final w in g) {
        final wordId = _uuid.v4();
        rows.add(
          SegmentsCompanion.insert(
            id: wordId,
            revisionId: revisionId,
            parentId: Value(groupId),
            type: 'word',
            speakerId: Value(s.speakerId),
            ordinal: wordOrdinal++,
            startUs: w.startUs,
            endUs: math.max(w.endUs, w.startUs + 1000),
            segmentText: Value(w.text),
            confidence: Value(w.confidence),
            uncertain: Value(w.uncertain),
            detailJson: Value(jsonEncode(w.detail)),
          ),
        );
        for (final (j, y) in w.syllables.indexed) {
          rows.add(
            SegmentsCompanion.insert(
              id: _uuid.v4(),
              revisionId: revisionId,
              parentId: Value(wordId),
              type: 'syllable',
              ordinal: j,
              startUs: y.startUs,
              endUs: math.max(y.endUs, y.startUs + 1000),
              segmentText: Value(y.text),
              dictStress: Value(y.stress),
            ),
          );
        }
        for (final (j, p) in w.phones.indexed) {
          rows.add(
            SegmentsCompanion.insert(
              id: _uuid.v4(),
              revisionId: revisionId,
              parentId: Value(wordId),
              type: 'phone',
              ordinal: j,
              startUs: p.startUs,
              endUs: math.max(p.endUs, p.startUs + 1000),
              segmentText: Value(p.text),
            ),
          );
        }
      }
    }
  }
  return rows;
}

/// One entry of a lesson's version history.
@immutable
class RevisionInfo {
  const RevisionInfo({required this.id, required this.createdAt, required this.edited, required this.active, required this.sentences});
  final String id;
  final DateTime createdAt;
  final bool edited;
  final bool active;
  final int sentences;
}

Future<List<RevisionInfo>> listRevisions(EchoDatabase db, String lessonId) async {
  final lesson = await (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).getSingle();
  final rows = await db
      .customSelect(
        '''
    SELECT r.id, r.created_at, r.pipeline_version,
           (SELECT COUNT(*) FROM segments s WHERE s.revision_id = r.id AND s.type = 'sentence') AS n
    FROM revisions r WHERE r.lesson_id = ? ORDER BY r.created_at DESC
    ''',
        variables: [Variable.withString(lessonId)],
        readsFrom: {db.revisions, db.segments},
      )
      .get();
  return [
    for (final r in rows)
      RevisionInfo(
        id: r.read<String>('id'),
        createdAt: r.read<DateTime>('created_at'),
        edited: r.read<String>('pipeline_version').endsWith('+edit'),
        active: r.read<String>('id') == lesson.activeRevisionId,
        sentences: r.read<int>('n'),
      ),
  ];
}

/// Makes an older revision the active one again. Nothing is deleted.
Future<void> restoreRevision(EchoDatabase db, String lessonId, String revisionId) async {
  final doc = await loadLessonDocument(db, revisionId);
  await (db.update(db.lessons)..where((l) => l.id.equals(lessonId))).write(LessonsCompanion(activeRevisionId: Value(revisionId), status: Value(doc.uncertainCount > 0 ? 'needs_review' : 'ready')));
}
