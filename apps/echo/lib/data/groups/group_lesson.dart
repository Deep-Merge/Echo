import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:echo_native/echo_native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../app_paths.dart';
import '../db/database.dart';
import 'sentence_groups.dart';

/// Measures pitch and loudness of a WAV file into an Echo feature file.
typedef GroupFeatureAnalyzer = Future<int> Function(String input, String output);

/// The analyzer group lessons use (a fake in tests).
final groupFeatureAnalyzerProvider = Provider<GroupFeatureAnalyzer>((ref) => FeatureFile.analyze);

class GroupLessonError implements Exception {
  const GroupLessonError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// A group's practice lesson, and how many of its saved sentences couldn't
/// be found any more (their lesson changed, or its audio is gone).
class GroupLesson {
  const GroupLesson(this.lessonId, {this.missing = 0});
  final String lessonId;
  final int missing;
}

const _lead = Duration(milliseconds: 300);
const _between = Duration(milliseconds: 700);
const _maxPad = Duration(milliseconds: 200);
const _version = 'group1';

/// Makes (or brings up to date) the lesson that practises group [groupId]:
/// its saved sentences one after another, each cut from its lesson's audio
/// with its words, groups and syllables, so every Studio mode works on it.
/// Nothing is rebuilt while the group and its lessons are unchanged.
Future<GroupLesson> buildGroupLesson(EchoDatabase db, AppPaths paths, String groupId, {required GroupFeatureAnalyzer analyze, DateTime? now}) async {
  final at = (now ?? DateTime.now()).toUtc();
  final group = await (db.select(db.sentenceGroups)..where((g) => g.id.equals(groupId))).getSingleOrNull();
  if (group == null) throw const GroupLessonError('This group no longer exists.');
  final saves =
      await (db.select(db.savedSentences)
            ..where((s) => s.groupId.equals(groupId))
            // Times are kept to the second: ties go in the order they were saved.
            ..orderBy([(s) => OrderingTerm.asc(s.createdAt), (s) => OrderingTerm.asc(const CustomExpression<int>('rowid'))]))
          .get();
  if (saves.isEmpty) throw const GroupLessonError('Nothing is saved in this group yet. Tap the heart on a sentence in the Studio to save it here.');

  final sources = <String, _Source?>{};
  final items = <_Item>[];
  var missing = 0;
  for (final save in saves) {
    final source = sources.containsKey(save.lessonId) ? sources[save.lessonId] : sources[save.lessonId] = await _Source.load(db, paths, save.lessonId);
    final item = source?.find(save);
    if (item == null) {
      missing++;
    } else if (!items.any((i) => i.source == item.source && i.sentence.id == item.sentence.id)) {
      items.add(item);
    }
  }
  if (items.isEmpty) {
    throw const GroupLessonError("None of this group's sentences can be found: their lessons were changed or their audio is missing.");
  }

  final lessonId = groupLessonId(groupId);
  final signature = sha1.convert(utf8.encode([_version, for (final i in items) '${i.source.revisionId}/${i.sentence.id}'].join('|'))).toString();
  final pipeline = 'group:$signature';
  final lesson = await (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).getSingleOrNull();
  if (lesson?.activeRevisionId != null) {
    final rev = await (db.select(db.revisions)..where((r) => r.id.equals(lesson!.activeRevisionId!))).getSingleOrNull();
    if (rev?.pipelineVersion == pipeline && File(p.join(groupAudioDir(paths, rev!.id).path, 'audio.wav')).existsSync()) {
      await (db.update(db.lessons)..where((l) => l.id.equals(lessonId))).write(LessonsCompanion(title: Value(group.name), lastOpenedAt: Value(at)));
      return GroupLesson(lessonId, missing: missing);
    }
  }

  // The audio: each sentence with a little of the quiet around it.
  final rate = (await items.first.source.pcm()).rate;
  final out = BytesBuilder(copy: false);
  var written = 0; // samples
  void silence(Duration d) {
    final n = d.inMicroseconds * rate ~/ 1000000;
    out.add(Uint8List(n * 2));
    written += n;
  }

  silence(_lead);
  final placed = <(_Item, int)>[]; // item, offset µs
  for (final item in items) {
    final pcm = await item.source.pcm();
    if (pcm.rate != rate) {
      missing++;
      continue;
    }
    final from = math.max(0, item.fromUs * rate ~/ 1000000);
    final to = math.min(pcm.samples.length, (item.toUs * rate + 999999) ~/ 1000000);
    if (to <= from) {
      missing++;
      continue;
    }
    final startUs = written * 1000000 ~/ rate;
    placed.add((item, startUs - from * 1000000 ~/ rate));
    out.add(Uint8List.sublistView(Int16List.sublistView(pcm.samples, from, to)));
    written += to - from;
    silence(_between);
  }
  if (placed.isEmpty) throw const GroupLessonError("This group's sentences couldn't be put together: their audio is missing.");

  final revisionId = 'rev-$groupId-${at.microsecondsSinceEpoch}';
  final dir = groupAudioDir(paths, revisionId)..createSync(recursive: true);
  final wav = File(p.join(dir.path, 'audio.wav'));
  await wav.writeAsBytes(_wav(out.takeBytes(), rate), flush: true);
  final durationUs = written * 1000000 ~/ rate;

  final featuresFile = File(p.join(paths.features.path, '$revisionId.ecft'));
  await featuresFile.parent.create(recursive: true);
  final part = '${featuresFile.path}.part';
  await analyze(wav.path, part);
  await File(part).rename(featuresFile.path);
  final features = FeatureFile.parse(await featuresFile.readAsBytes());

  final old = await (db.select(db.revisions)..where((r) => r.lessonId.equals(lessonId))).get();
  final mediaId = 'media-$revisionId';
  await db.transaction(() async {
    if (lesson == null) {
      await db.into(db.lessons).insert(LessonsCompanion.insert(id: lessonId, title: group.name, sourceType: 'group', status: const Value('ready'), createdAt: at));
    }
    await db
        .into(db.mediaItems)
        .insert(
          MediaItemsCompanion.insert(id: mediaId, relativePath: paths.relative(wav.path), checksum: signature, durationUs: durationUs, channels: 1, sampleRate: rate, origin: 'group', createdAt: at),
        );
    await db
        .into(db.featureTracks)
        .insert(
          FeatureTracksCompanion.insert(
            id: 'track-$revisionId',
            mediaId: mediaId,
            kind: 'pitch',
            extractorVersion: 'echo-native',
            hopUs: features.hopUs,
            baselineHz: Value(features.medianHz > 0 ? features.medianHz : null),
            cachePath: paths.relative(featuresFile.path),
          ),
        );
    await db
        .into(db.revisions)
        .insert(
          RevisionsCompanion.insert(
            id: revisionId,
            lessonId: lessonId,
            originalText: Value(placed.map((e) => e.$1.text).join('\n')),
            mediaId: Value(mediaId),
            pipelineVersion: pipeline,
            createdAt: at,
          ),
        );

    // Each lesson's speakers, kept apart: their voices have their own pitch.
    final speakers = <String, String>{};
    Future<String?> speakerOf(_Source source, String? id) async {
      if (id == null) return null;
      final sp = source.speakers[id];
      if (sp == null) return null;
      final key = '${source.lessonId}/$id';
      final known = speakers[key];
      if (known != null) return known;
      final mine = '$revisionId-sp${speakers.length}';
      await db
          .into(db.speakers)
          .insert(SpeakersCompanion.insert(id: mine, lessonId: lessonId, label: sp.label, baselineHz: Value(sp.baselineHz), isSynthetic: Value(sp.isSynthetic), voiceId: Value(sp.voiceId)));
      return speakers[key] = mine;
    }

    var n = 0;
    final ends = (from: 0, to: durationUs);
    for (final (k, (item, offset)) in placed.indexed) {
      Future<void> copy(Segment row, String? parent, int ordinal, String? detail) async {
        final id = '$revisionId-${n++}';
        final start = (row.startUs + offset).clamp(ends.from, ends.to - 1);
        final end = math.max(start + 1, (row.endUs + offset).clamp(ends.from, ends.to));
        await db
            .into(db.segments)
            .insert(
              SegmentsCompanion.insert(
                id: id,
                revisionId: revisionId,
                parentId: Value(parent),
                type: row.type,
                speakerId: Value(await speakerOf(item.source, row.speakerId)),
                ordinal: ordinal,
                startUs: start,
                endUs: end,
                segmentText: Value(row.segmentText),
                confidence: Value(row.confidence),
                dictStress: Value(row.dictStress),
                uncertain: Value(row.uncertain),
                detailJson: Value(detail),
              ),
            );
        for (final child in item.source.children[row.id] ?? const <Segment>[]) {
          await copy(child, id, child.ordinal, child.detailJson);
        }
      }

      await copy(item.sentence, null, k, jsonEncode(item.note));
    }
    await (db.update(
      db.lessons,
    )..where((l) => l.id.equals(lessonId))).write(LessonsCompanion(title: Value(group.name), activeRevisionId: Value(revisionId), status: const Value('ready'), lastOpenedAt: Value(at)));
  });

  // Older versions keep their rows (and the practice recorded on them), not their audio.
  for (final r in old) {
    final d = groupAudioDir(paths, r.id);
    if (await d.exists()) await d.delete(recursive: true);
    final f = File(p.join(paths.features.path, '${r.id}.ecft'));
    if (await f.exists()) await f.delete();
  }
  return GroupLesson(lessonId, missing: missing);
}

/// What the Studio shows about a sentence practised in a group: the lesson
/// it came from and the idioms it uses.
class SavedNote {
  const SavedNote({required this.lessonId, required this.lessonTitle, this.idioms = const []});
  final String lessonId;
  final String lessonTitle;

  /// (phrase, meaning) pairs.
  final List<(String, String)> idioms;

  static SavedNote? fromJson(Object? j) {
    if (j is! Map || j['kind'] != 'saved') return null;
    return SavedNote(
      lessonId: j['lesson'] as String? ?? '',
      lessonTitle: j['title'] as String? ?? '',
      idioms: [
        for (final i in (j['idioms'] as List? ?? const []))
          if (i is Map && i['phrase'] is String) (i['phrase'] as String, i['meaning'] as String? ?? ''),
      ],
    );
  }

  Map<String, Object?> toJson() => {
    'kind': 'saved',
    'lesson': lessonId,
    'title': lessonTitle,
    'idioms': [
      for (final (phrase, meaning) in idioms) {'phrase': phrase, 'meaning': meaning},
    ],
  };
}

class _Item {
  _Item(this.source, this.sentence, this.fromUs, this.toUs, this.text, this.note);
  final _Source source;
  final Segment sentence;

  /// The stretch of the lesson's audio to cut: the sentence and a little quiet.
  final int fromUs;
  final int toUs;
  final String text;
  final Map<String, Object?> note;
}

/// A lesson sentences are saved from: its current version, read once.
class _Source {
  _Source._(this.lessonId, this.title, this.revisionId, this.audio, this.rows, this.speakers);
  final String lessonId;
  final String title;
  final String revisionId;
  final File audio;
  final List<Segment> rows;
  final Map<String, Speaker> speakers;

  late final children = () {
    final out = <String, List<Segment>>{};
    for (final r in rows) {
      if (r.parentId != null) (out[r.parentId!] ??= []).add(r);
    }
    for (final list in out.values) {
      list.sort((a, b) => a.ordinal.compareTo(b.ordinal));
    }
    return out;
  }();

  late final sentences = [
    for (final r in rows)
      if (r.type == 'sentence' && r.parentId == null) r,
  ]..sort((a, b) => a.ordinal.compareTo(b.ordinal));

  /// The words of [sentence], in order.
  List<Segment> wordsOf(Segment sentence) => [
    for (final g in children[sentence.id] ?? const <Segment>[])
      if (g.type == 'word')
        g
      else ...[
        for (final w in children[g.id] ?? const <Segment>[])
          if (w.type == 'word') w,
      ],
  ];

  static Future<_Source?> load(EchoDatabase db, AppPaths paths, String lessonId) async {
    final lesson = await (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).getSingleOrNull();
    if (lesson?.activeRevisionId == null) return null;
    final job =
        await (db.select(db.jobs)
              ..where((j) => j.lessonId.equals(lessonId) & j.operation.equals('import'))
              ..limit(1))
            .getSingleOrNull();
    if (job == null) return null;
    final audio = File(p.join(paths.jobDir(job.id).path, 'audio.wav'));
    if (!audio.existsSync()) return null;
    final rows = await (db.select(db.segments)..where((s) => s.revisionId.equals(lesson!.activeRevisionId!))).get();
    final speakers = await (db.select(db.speakers)..where((s) => s.lessonId.equals(lessonId))).get();
    return _Source._(lessonId, lesson!.title, lesson.activeRevisionId!, audio, rows, {for (final s in speakers) s.id: s});
  }

  _Pcm? _pcm;
  Future<_Pcm> pcm() async => _pcm ??= _readWav(await audio.readAsBytes());

  /// The sentence [save] points at: the same one, or (after the lesson was
  /// edited) the one with the same words.
  _Item? find(SavedSentence save) {
    var k = sentences.indexWhere((s) => s.id == save.segmentId);
    if (k < 0) {
      final key = sentenceKey(save.sentenceText);
      k = sentences.indexWhere((s) => sentenceKey(_text(s)) == key);
    }
    if (k < 0) return null;
    final s = sentences[k];
    final words = wordsOf(s);
    if (words.isEmpty) return null;
    final start = words.first.startUs, end = words.last.endUs;
    final before = k == 0 ? start : start - _endOf(sentences[k - 1]);
    final after = k + 1 < sentences.length ? _startOf(sentences[k + 1]) - end : _maxPad.inMicroseconds;
    final pad = _maxPad.inMicroseconds;
    return _Item(
      this,
      s,
      start - math.max(0, math.min(pad, before ~/ 2)),
      end + math.max(0, math.min(pad, after ~/ 2)),
      _text(s),
      SavedNote(lessonId: lessonId, lessonTitle: title, idioms: _idioms(s.detailJson)).toJson(),
    );
  }

  String _text(Segment s) => wordsOf(s).map((w) => w.segmentText).join(' ');
  int _startOf(Segment s) => wordsOf(s).firstOrNull?.startUs ?? s.startUs;
  int _endOf(Segment s) => wordsOf(s).lastOrNull?.endUs ?? s.endUs;
}

/// The idioms a sentence's note names (an idiom lesson's, or a conversation line's).
List<(String, String)> _idioms(String? json) {
  if (json == null) return const [];
  Object? j;
  try {
    j = jsonDecode(json);
  } on FormatException {
    return const [];
  }
  if (j is! Map) return const [];
  if (j['phrase'] is String) return [(j['phrase'] as String, j['meaning'] as String? ?? '')];
  return [
    for (final i in (j['idioms'] as List? ?? const []))
      if (i is Map && i['phrase'] is String) (i['phrase'] as String, i['meaning'] as String? ?? ''),
  ];
}

class _Pcm {
  const _Pcm(this.rate, this.samples);
  final int rate;
  final Int16List samples;
}

/// 16-bit PCM WAV (the first channel when there are more).
_Pcm _readWav(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  if (bytes.length < 12 || String.fromCharCodes(bytes.sublist(0, 4)) != 'RIFF' || String.fromCharCodes(bytes.sublist(8, 12)) != 'WAVE') {
    throw const GroupLessonError("A lesson's audio isn't a WAV file.");
  }
  var channels = 1, rate = 16000, bits = 16;
  var at = 12;
  while (at + 8 <= bytes.length) {
    final id = String.fromCharCodes(bytes.sublist(at, at + 4));
    final size = data.getUint32(at + 4, Endian.little);
    final body = at + 8;
    if (id == 'fmt ') {
      channels = data.getUint16(body + 2, Endian.little);
      rate = data.getUint32(body + 4, Endian.little);
      bits = data.getUint16(body + 14, Endian.little);
    } else if (id == 'data') {
      if (bits != 16) throw const GroupLessonError("A lesson's audio isn't 16-bit.");
      final frames = math.min(size, bytes.length - body) ~/ (2 * channels);
      final out = Int16List(frames);
      for (var f = 0; f < frames; f++) {
        out[f] = data.getInt16(body + f * 2 * channels, Endian.little);
      }
      return _Pcm(rate, out);
    }
    at = body + size + (size.isOdd ? 1 : 0);
  }
  throw const GroupLessonError("A lesson's audio has no samples.");
}

Uint8List _wav(Uint8List pcm, int rate) {
  final head = ByteData(44);
  void tag(int at, String v) {
    for (var i = 0; i < 4; i++) {
      head.setUint8(at + i, v.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  head.setUint32(4, 36 + pcm.length, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  head.setUint32(16, 16, Endian.little);
  head.setUint16(20, 1, Endian.little);
  head.setUint16(22, 1, Endian.little);
  head.setUint32(24, rate, Endian.little);
  head.setUint32(28, rate * 2, Endian.little);
  head.setUint16(32, 2, Endian.little);
  head.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  head.setUint32(40, pcm.length, Endian.little);
  return (BytesBuilder(copy: false)
        ..add(head.buffer.asUint8List())
        ..add(pcm))
      .takeBytes();
}
