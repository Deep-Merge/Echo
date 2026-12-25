import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:echo_native/echo_native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../data/app_paths.dart';
import '../../data/database_provider.dart';
import '../../data/db/database.dart';
import '../../data/groups/group_lesson.dart';
import '../../data/groups/sentence_groups.dart';
import '../../data/jobs/job_runner.dart' show idiomSetOf;
import '../../data/lessons/conversation.dart';
import '../../data/lessons/idiom_set.dart';
import '../../practice/prosody.dart';

/// A thought group: words [first, end) of its sentence.
class StudioGroup {
  const StudioGroup(this.id, this.first, this.end);
  final String id;
  final int first;
  final int end;
}

class StudioSentence {
  StudioSentence({required this.id, required this.speakerId, required this.words, required this.groups, this.note, this.turn, this.saved});
  final String id;
  final String? speakerId;
  final List<SpokenWord> words;
  final List<StudioGroup> groups;

  /// In an idiom lesson: the idiom this sentence belongs to.
  final SentenceNote? note;

  /// In a conversation: whose line this is, and the idioms it uses.
  final TurnNote? turn;

  /// In a group of saved sentences: the lesson it came from, its idioms.
  final SavedNote? saved;

  /// The learner's own line in a conversation.
  bool get mine => turn?.me ?? false;

  int get startUs => words.first.startUs;
  int get endUs => words.last.endUs;
  String get text => words.map((w) => w.text).join(' ');
  int groupOf(int word) => groups.indexWhere((g) => word >= g.first && word < g.end);
}

/// Everything the Studio needs to show and practice one lesson.
class StudioLesson {
  StudioLesson({
    required this.lessonId,
    required this.title,
    required this.revisionId,
    required this.audioPath,
    required this.features,
    required this.baselines,
    required this.sentences,
    required this.speakerLabels,
    this.resumeSentence = 0,
    this.fromScript = false,
    this.conversation = false,
    this.group = false,
  });

  final String lessonId;
  final String title;
  final String revisionId;

  /// The 16 kHz audio the words were aligned on and the features measured
  /// from, so what is heard and what is drawn share one clock.
  final String audioPath;
  final FeatureFile features;

  /// Robust median pitch per speaker id (null key: whole recording).
  final Map<String?, double> baselines;
  final List<StudioSentence> sentences;
  final Map<String, String> speakerLabels;

  /// The sentence the learner was on when they last left this lesson.
  final int resumeSentence;

  /// Voiced from a script (an idiom set) rather than imported from a recording.
  final bool fromScript;

  /// Voiced from a conversation (tagged so when it was made).
  final bool conversation;

  /// Saved sentences practised together (a group from the Review page),
  /// not a lesson of its own: not edited, its sentences not saved again.
  final bool group;

  /// A conversation to role-play: the learner's lines are practised, the
  /// others' lines are heard before them.
  bool get isConversation => conversation || sentences.any((s) => s.turn != null);

  /// Made from an idiom set: edited as idioms. Known from how the lesson was
  /// made, so it holds even when the Editor removed the tagged sentences.
  bool get isIdioms => !isConversation && (fromScript || sentences.any((s) => s.note != null));

  /// In a conversation, the learner's lines (sentence indexes); else empty.
  late final List<int> myLines = [
    for (var k = 0; k < sentences.length; k++)
      if (sentences[k].mine) k,
  ];

  /// The learner's turns, each (first, last) sentence: an answer of several
  /// sentences is practised sentence by sentence, but said as one answer.
  late final List<(int, int)> myTurns = () {
    final out = <(int, int)>[];
    for (final k in myLines) {
      final t = sentences[k].turn;
      if (out.isNotEmpty) {
        final (a, b) = out.last;
        final prev = sentences[b].turn;
        if (b == k - 1 && t != null && prev != null && (t.parts > 1 || prev.parts > 1) && t.turn == prev.turn) {
          out[out.length - 1] = (a, k);
          continue;
        }
      }
      out.add((k, k));
    }
    return out;
  }();

  /// The learner's turn holding sentence [i]; null when it isn't theirs.
  (int, int)? turnOf(int i) {
    for (final t in myTurns) {
      if (t.$1 <= i && i <= t.$2) return t;
    }
    return null;
  }

  /// Some answer has several sentences.
  bool get longAnswers => myTurns.any((t) => t.$2 > t.$1);

  /// The other person's lines just before sentence [i] (first, last), heard
  /// before the learner answers; null when [i] is not the learner's line or
  /// nobody speaks before it.
  (int, int)? cueOf(int i) {
    if (!isConversation || i <= 0 || i >= sentences.length || !sentences[i].mine) return null;
    var first = i;
    while (first > 0 && !sentences[first - 1].mine && sentences[first - 1].turn != null) {
      first--;
    }
    return first == i ? null : (first, i - 1);
  }

  /// The learner's line [delta] lines from [i] (a conversation's other lines
  /// are skipped), or null at either end.
  int? step(int i, int delta) {
    if (!isConversation || myLines.isEmpty) {
      final k = i + delta;
      return k >= 0 && k < sentences.length ? k : null;
    }
    if (delta > 0) return myLines.where((k) => k > i).firstOrNull;
    return myLines.where((k) => k < i).lastOrNull;
  }

  /// Which sentence [i] is, for its takes: its own lesson and its words. In
  /// a group of saved sentences, the lesson it was saved from, so takes made
  /// in either place are found from both.
  String keyOf(int i) {
    final s = sentences[i];
    return takeKey(s.saved?.lessonId ?? lessonId, s.text);
  }

  late final _tracks = <String?, ProsodyTrack>{};

  /// The reference frames relative to [speakerId]'s own baseline.
  ProsodyTrack track(String? speakerId) => _tracks.putIfAbsent(
        speakerId,
        () => ProsodyTrack(hopUs: features.hopUs, hz: features.hz, confidence: features.confidence, intensityDb: features.intensityDb, baselineHz: baselines[speakerId] ?? baselines[null]!),
      );
}

class StudioLoadError implements Exception {
  const StudioLoadError(this.message);
  final String message;
  @override
  String toString() => message;
}

final studioLessonProvider = FutureProvider.autoDispose.family<StudioLesson, String>((ref, lessonId) async {
  final db = ref.watch(databaseProvider);
  final paths = ref.watch(appPathsProvider);
  return loadStudioLesson(db, paths, lessonId);
});

Future<StudioLesson> loadStudioLesson(EchoDatabase db, AppPaths paths, String lessonId) async {
  final lesson = await (db.select(db.lessons)..where((l) => l.id.equals(lessonId))).getSingleOrNull();
  if (lesson == null) throw const StudioLoadError('This lesson no longer exists.');
  final revisionId = lesson.activeRevisionId;
  if (revisionId == null) throw const StudioLoadError('This lesson is still being prepared.');
  final revision = await (db.select(db.revisions)..where((r) => r.id.equals(revisionId))).getSingle();

  final job = await (db.select(db.jobs)
        ..where((j) => j.lessonId.equals(lessonId) & j.operation.equals('import'))
        ..limit(1))
      .getSingleOrNull();
  final group = lesson.sourceType == 'group';
  final audio = group
      ? p.join(groupAudioDir(paths, revisionId).path, 'audio.wav')
      : job == null
          ? null
          : p.join(paths.jobDir(job.id).path, 'audio.wav');
  if (audio == null || !File(audio).existsSync()) {
    throw StudioLoadError(group ? "This group's audio is missing. Open it again from Review to put it back together." : "This lesson's audio is missing. Import the file again to practice it.");
  }

  final track = revision.mediaId == null
      ? null
      : await (db.select(db.featureTracks)
            ..where((f) => f.mediaId.equals(revision.mediaId!) & f.kind.equals('pitch'))
            ..limit(1))
          .getSingleOrNull();
  final featureFile = track == null ? null : File(paths.absolute(track.cachePath));
  if (featureFile == null || !featureFile.existsSync()) {
    throw const StudioLoadError("This lesson's pitch analysis is missing. Import the file again to practice it.");
  }
  final features = FeatureFile.parse(featureFile.readAsBytesSync()); // small; sync keeps tests simple

  final speakers = await (db.select(db.speakers)..where((s) => s.lessonId.equals(lessonId))).get();
  final rows = await (db.select(db.segments)..where((s) => s.revisionId.equals(revisionId))).get();
  final children = <String?, List<Segment>>{};
  for (final r in rows) {
    (children[r.parentId] ??= []).add(r);
  }
  for (final list in children.values) {
    list.sort((a, b) => a.ordinal.compareTo(b.ordinal));
  }
  List<Segment> kids(String? id, String type) => [
        for (final c in children[id] ?? const <Segment>[])
          if (c.type == type) c,
      ];

  final sentences = <StudioSentence>[];
  for (final s in kids(null, 'sentence')) {
    final words = <SpokenWord>[];
    final groups = <StudioGroup>[];
    for (final g in kids(s.id, 'group')) {
      final first = words.length;
      for (final w in kids(g.id, 'word')) {
        words.add(SpokenWord(w.segmentText, w.startUs, w.endUs, syllables: [for (final y in kids(w.id, 'syllable')) Syllable(y.startUs, y.endUs, stress: y.dictStress)]));
      }
      if (words.length > first) groups.add(StudioGroup(g.id, first, words.length));
    }
    if (words.isNotEmpty) {
      final detail = _detail(s.detailJson);
      sentences.add(
        StudioSentence(id: s.id, speakerId: s.speakerId, words: words, groups: groups, note: SentenceNote.fromJson(detail), turn: TurnNote.fromJson(detail), saved: SavedNote.fromJson(detail)),
      );
    }
  }
  if (sentences.isEmpty) throw const StudioLoadError('This lesson has no sentences yet. Open it in the editor to add some.');

  // Before the Editor kept sentence notes, saving an idiom lesson there
  // dropped them all: find each sentence again in the set it was voiced from.
  final conversation = lesson.sourceType == 'script' && (lesson.tagsJson.contains('"Conversation"') || sentences.any((s) => s.turn != null));
  if (lesson.sourceType == 'script' && !conversation && sentences.any((s) => s.note == null)) {
    final set = await idiomSetOf(db, lessonId);
    if (set != null) {
      for (final (k, s) in sentences.indexed) {
        if (s.note != null) continue;
        final note = noteOf(set.idioms, s.text);
        if (note != null) sentences[k] = StudioSentence(id: s.id, speakerId: s.speakerId, words: s.words, groups: s.groups, note: note);
      }
    }
  }

  final whole = features.medianHz > 0 ? features.medianHz : (track?.baselineHz ?? 150.0);
  return StudioLesson(
    lessonId: lessonId,
    title: lesson.title,
    revisionId: revisionId,
    audioPath: audio,
    features: features,
    baselines: {
      null: whole,
      for (final sp in speakers)
        if (sp.baselineHz != null && sp.baselineHz! > 0) sp.id: sp.baselineHz!,
    },
    sentences: sentences,
    // Only the voices of this version: a lesson voiced again keeps its old one for history.
    speakerLabels: {
      for (final sp in speakers)
        if (sentences.any((s) => s.speakerId == sp.id)) sp.id: sp.label,
    },
    resumeSentence: _onMyLine(resumeIndex(lesson.lastPositionJson, sentences), sentences),
    fromScript: lesson.sourceType == 'script',
    conversation: conversation,
    group: group,
  );
}

Object? _detail(String? json) {
  if (json == null) return null;
  try {
    return jsonDecode(json);
  } on FormatException {
    return null;
  }
}

/// In a conversation, a lesson opens on one of the learner's lines.
int _onMyLine(int at, List<StudioSentence> sentences) {
  if (!sentences.any((s) => s.mine) || sentences[at].mine) return at;
  for (var k = at; k < sentences.length; k++) {
    if (sentences[k].mine) return k;
  }
  return sentences.indexWhere((s) => s.mine);
}

/// Which line [i] is, for the Studio's header: ("Sentence 3", false),
/// (" of 12", true); in a conversation ("Your line 2", false), (" of 4",
/// true), or ("Interviewer’s line", false).
List<(String, bool)> whereInLesson(StudioLesson lesson, int i) {
  final s = lesson.sentences[i];
  if (!lesson.isConversation || lesson.myLines.isEmpty) return [('Sentence ${i + 1}', false), (' of ${lesson.sentences.length}', true)];
  if (!s.mine) return [('${s.turn?.name ?? 'Their'}’s line', false)];
  if (lesson.longAnswers) {
    final t = lesson.turnOf(i)!;
    return [('Your answer ${lesson.myTurns.indexOf(t) + 1}', false), (' of ${lesson.myTurns.length}', true), if (t.$2 > t.$1) (' · sentence ${i - t.$1 + 1} of ${t.$2 - t.$1 + 1}', true)];
  }
  return [('Your line ${lesson.myLines.indexOf(i) + 1}', false), (' of ${lesson.myLines.length}', true)];
}

/// Where to reopen a lesson, from what [positionJson] recorded: the same
/// sentence by id (the transcript may have been edited since), else the same
/// number, else the start.
int resumeIndex(String? positionJson, List<StudioSentence> sentences) {
  if (positionJson == null || sentences.isEmpty) return 0;
  try {
    final m = jsonDecode(positionJson) as Map;
    final byId = sentences.indexWhere((s) => s.id == m['sentence_id']);
    if (byId >= 0) return byId;
    final n = m['sentence'];
    return n is int ? n.clamp(0, sentences.length - 1) : 0;
  } catch (_) {
    return 0;
  }
}

/// The JSON [resumeIndex] reads back.
String positionJson(int sentence, String sentenceId) => jsonEncode({'sentence': sentence, 'sentence_id': sentenceId});

/// Practice state of a segment, for the groups column.
enum UnitStatus { fresh, practiced, matchedWithHelp, recalled }

/// Best status per segment id (sentences and groups) of a lesson: a take
/// whose chosen cue was praise counts as a match; in Blind recall, as
/// recalled. Takes of the same sentence made elsewhere (in its own lesson,
/// or a group of saved sentences holding it) count too.
final unitStatusProvider = StreamProvider.autoDispose.family<Map<String, UnitStatus>, StudioLesson>((ref, lesson) {
  final db = ref.watch(databaseProvider);
  final keys = <String, List<int>>{};
  for (var i = 0; i < lesson.sentences.length; i++) {
    (keys[lesson.keyOf(i)] ??= []).add(i);
  }
  return db
      .customSelect(
        'SELECT a.segment_id AS s, a.revision_id AS rev, a.mode AS m, a.sentence_key AS k, a.word_first AS f, a.word_end AS e, '
        'c.metrics_json AS j, sg.type AS t, sg.parent_id AS parent FROM attempts a '
        'LEFT JOIN comparisons c ON c.attempt_id = a.id LEFT JOIN segments sg ON sg.id = a.segment_id '
        'WHERE a.revision_id = ? OR a.sentence_key IN (${List.filled(keys.length, '?').join(', ')})',
        variables: [Variable.withString(lesson.revisionId), for (final k in keys.keys) Variable.withString(k)],
        readsFrom: {db.attempts, db.comparisons, db.segments},
      )
      .watch()
      .map((rows) {
        final out = <String, UnitStatus>{};
        void raise(String id, UnitStatus s) {
          final old = out[id];
          if (old == null || s.index > old.index) out[id] = s;
        }

        for (final r in rows) {
          final json = r.readNullable<String>('j');
          final cue = json == null ? null : (jsonDecode(json) as Map)['cue'] as String?;
          final matched = cue != null && cue.startsWith('match.');
          final s = !matched ? UnitStatus.practiced : (const {'blind_recall', 'role_play'}.contains(r.read<String>('m')) ? UnitStatus.recalled : UnitStatus.matchedWithHelp);
          if (r.read<String>('rev') == lesson.revisionId) {
            raise(r.read<String>('s'), s);
            // Practising part of a sentence counts as practising the sentence; a
            // match only counts for the part that matched.
            final parent = r.readNullable<String>('parent');
            if (r.readNullable<String>('t') == 'group' && parent != null) raise(parent, UnitStatus.practiced);
            continue;
          }
          // Made elsewhere: found by its sentence and the words it took.
          for (final i in keys[r.readNullable<String>('k')] ?? const <int>[]) {
            final sentence = lesson.sentences[i];
            final first = r.readNullable<int>('f') ?? 0, end = r.readNullable<int>('e') ?? sentence.words.length;
            if (first == 0 && end == sentence.words.length) {
              raise(sentence.id, s);
              continue;
            }
            raise(sentence.id, UnitStatus.practiced);
            final g = sentence.groups.where((g) => g.first == first && g.end == end).firstOrNull;
            if (g != null) raise(g.id, s);
          }
        }
        return out;
      });
});
