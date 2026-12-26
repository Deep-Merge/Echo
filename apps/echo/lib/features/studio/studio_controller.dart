// The practice engine (plan §6): one state machine per open lesson.
//
//   ready -> preview (listen xN) -> countdown -> capture -> checking
//         -> coach -> { try again | next | finish }
//
// Every flow carries a token; selecting another unit, Esc or leaving the
// Studio bumps it, so late timers and analysis results are dropped.

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:echo_native/echo_native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../app/clock.dart';
import '../../app/preferences.dart';
import '../../data/app_paths.dart';
import '../../data/database_provider.dart';
import '../../data/db/database.dart' show LessonsCompanion;
import '../../platform/studio_audio.dart';
import '../../platform/worker/worker_client.dart';
import '../../platform/worker/worker_provider.dart';
import '../../link/link_client.dart';
import '../../link/phone_link.dart';
import '../../platform/device.dart';
import '../../practice/coach.dart';
import '../../practice/compare.dart';
import '../../practice/overlay_mix.dart';
import '../../practice/prosody.dart';
import '../../practice/take_analysis.dart';
import 'mock_conversation.dart';
import 'studio_data.dart';
import 'studio_store.dart';

enum PracticeMode {
  listen('Listen', 'listen'),
  echo('Echo', 'echo'),
  buildUp('Build up', 'build_up'),
  blindRecall('Blind recall', 'blind_recall');

  const PracticeMode(this.label, this.dbName);
  final String label;
  final String dbName;
}

enum Phase { ready, preview, countdown, capture, checking, coach }

/// What a play button plays: the original, my take, one after the other
/// (both), or the two at the same time (together).
enum PlaySource { original, mine, both, together, lesson, conversation }

/// What the Studio marks before you speak. Each can be switched off as the
/// learner improves; with none, only the plain text shows until a take is
/// compared. The comparison itself never depends on them.
enum Hint {
  stress('Stress', 'Bold, underlined words carry the emphasis'),
  syllables('Word stress', 'The stressed syllable of each key word: coloured, with a dot above'),
  pauses('Pauses', '‖ where the speaker pauses'),
  melody('Rise and fall', 'Arrows at group ends, and the original pitch line before you speak');

  const Hint(this.label, this.description);
  final String label;
  final String description;
}

const _hintsKey = 'studio.hints';

/// The hints there were when the choice was saved: one added since is on.
const _hintsOfferedKey = 'studio.hintsOffered';
const _countdownKey = 'studio.countdownMs';
const _zoomKey = 'studio.graphZoom';
const _myLinesKey = 'conversation.showMyLines';

/// Graph zoom steps: below 1 fits more of a sentence on screen (smaller
/// words, shorter rows), above 1 spreads it out.
const graphZooms = [0.5, 0.6, 0.75, 0.9, 1.0, 1.25, 1.5];

/// How far the mouse must travel across the graph before a drag makes a loop.
const loopDragMin = 24.0;

/// Countdown choices before recording, in ms (0: record at once).
const countdownChoices = [0, 500, 1000, 1500, 3000];

/// Audio around an auditioned word or cue, so its first and last sounds are heard.
const contextUs = 150000;

/// Padding around a played unit: onsets and released final consonants
/// often sit just outside the aligned word edges.
const unitLeadUs = 60000;
const unitTailUs = 120000;

const speedChoices = [0.5, 0.6, 0.7, 0.75, 0.8, 0.85, 0.9, 1.0, 1.1, 1.25];

/// Words [first, end) of a sentence: what is played and practiced.
@immutable
class PracticeUnit {
  const PracticeUnit(this.sentence, this.first, this.end);
  final int sentence;
  final int first;
  final int end;

  @override
  bool operator ==(Object other) => other is PracticeUnit && other.sentence == sentence && other.first == first && other.end == end;
  @override
  int get hashCode => Object.hash(sentence, first, end);
}

/// A take just recorded: saved, its sound measured, its words not yet
/// checked. [analysis] is null when there was no speech in it.
class CapturedTake {
  const CapturedTake({required this.attemptId, required this.path, required this.quality, required this.status, required this.analysis});
  final String attemptId;
  final String path;
  final QualityReport quality;
  final String status;
  final SlotAnalysis? analysis;
}

/// One analysed take.
class TakeResult {
  const TakeResult({
    required this.attemptId,
    required this.unit,
    required this.path,
    required this.track,
    required this.content,
    required this.comparison,
    required this.coaching,
    required this.quality,
    required this.mode,
  });

  final String attemptId;
  final PracticeUnit unit;
  final String path;

  /// The take's frames relative to the learner's baseline; null when the
  /// signal check stopped before analysis.
  final ProsodyTrack? track;
  final TakeAnalysis? content;
  final Comparison comparison;
  final Coaching coaching;
  final QualityReport? quality;
  final PracticeMode mode;

  /// Quality issues worth mentioning even when the take was compared.
  List<String> get warnings => [
    for (final f in quality?.flags ?? const <QualityFlag>{})
      if (f == QualityFlag.clipping || f == QualityFlag.tooQuiet || f == QualityFlag.noisy || f == QualityFlag.dropouts) f.label,
  ];
}

@immutable
class StudioState {
  const StudioState({
    this.sentence = 0,
    this.group,
    this.loop,
    this.mode = PracticeMode.echo,
    this.phase = Phase.ready,
    this.source = PlaySource.original,
    this.repeats = 1,
    this.speed = 1.0,
    this.gapMs = 600,
    this.countdownMs = 1000,
    this.graphZoom = 1.0,
    this.hints = const {Hint.stress, Hint.pauses, Hint.melody},
    this.takes = const [],
    this.buildStep = 0,
    this.countdown = 0,
    this.notice,
    this.playing = false,
    this.loadingAudio = false,
    this.conversation,
    this.showMyLines = false,
  });

  final int sentence;

  /// Selected thought group; null practices the whole sentence.
  final int? group;

  /// A–B loop over reference time, set by dragging across words.
  final (int, int)? loop;
  final PracticeMode mode;
  final Phase phase;

  /// What is playing (with [playing]): the original, my take, or both.
  final PlaySource source;

  /// Plays per press; 0 repeats until stopped.
  final int repeats;
  final double speed;

  /// Silence between repeats, and before speaking in Echo mode.
  final int gapMs;

  /// Countdown before recording starts (0: none).
  final int countdownMs;

  /// How large the melody graph is drawn; one of [graphZooms].
  final double graphZoom;

  /// Marks shown before speaking; see [Hint].
  final Set<Hint> hints;
  bool get hintsHidden => hints.isEmpty;
  bool hint(Hint h) => hints.contains(h);

  /// This session's takes, oldest first.
  final List<TakeResult> takes;

  /// Build up: index into [StudioController.buildSteps].
  final int buildStep;

  /// Beats left before capture starts.
  final int countdown;

  /// A short line about what just happened or what to do.
  final String? notice;
  final bool playing;

  /// The lesson audio is still being decoded (seconds for a long lesson).
  final bool loadingAudio;

  /// A mock conversation, running or with its report showing; null otherwise.
  final MockConversation? conversation;

  /// In a mock conversation, the learner's own lines are on screen.
  final bool showMyLines;

  StudioState copyWith({
    int? sentence,
    Object? group = _keep,
    Object? loop = _keep,
    PracticeMode? mode,
    Phase? phase,
    PlaySource? source,
    int? repeats,
    double? speed,
    int? gapMs,
    int? countdownMs,
    double? graphZoom,
    Set<Hint>? hints,
    List<TakeResult>? takes,
    int? buildStep,
    int? countdown,
    Object? notice = _keep,
    bool? playing,
    bool? loadingAudio,
    Object? conversation = _keep,
    bool? showMyLines,
  }) => StudioState(
    sentence: sentence ?? this.sentence,
    group: identical(group, _keep) ? this.group : group as int?,
    loop: identical(loop, _keep) ? this.loop : loop as (int, int)?,
    mode: mode ?? this.mode,
    phase: phase ?? this.phase,
    source: source ?? this.source,
    repeats: repeats ?? this.repeats,
    speed: speed ?? this.speed,
    gapMs: gapMs ?? this.gapMs,
    countdownMs: countdownMs ?? this.countdownMs,
    graphZoom: graphZoom ?? this.graphZoom,
    hints: hints ?? this.hints,
    takes: takes ?? this.takes,
    buildStep: buildStep ?? this.buildStep,
    countdown: countdown ?? this.countdown,
    notice: identical(notice, _keep) ? this.notice : notice as String?,
    playing: playing ?? this.playing,
    loadingAudio: loadingAudio ?? this.loadingAudio,
    conversation: identical(conversation, _keep) ? this.conversation : conversation as MockConversation?,
    showMyLines: showMyLines ?? this.showMyLines,
  );

  bool get busy => phase == Phase.preview || phase == Phase.countdown || phase == Phase.capture || phase == Phase.checking;

  /// Words and curve are hidden while recalling, until the take is analysed.
  bool get concealed => mode == PracticeMode.blindRecall && phase != Phase.coach && phase != Phase.ready;
}

const _keep = Object();

/// Transcribes and aligns a take (`take.analyze`); overridable in tests.
typedef TakeAnalyzer = Future<TakeAnalysis> Function(String path, String text);

final takeAnalyzerProvider = Provider<TakeAnalyzer>((ref) {
  return (path, text) async {
    if (ref.read(isPhoneProvider)) {
      // The phone has no worker: the PC checks the words, when it is reachable.
      // Otherwise the comparison is approximate (see _analyzeTake).
      final link = ref.read(phoneLinkProvider.notifier).client;
      if (link == null) throw const WorkerException('worker_unavailable', 'Pair with Echo on your PC to check your words.');
      try {
        return TakeAnalysis.fromJson(await link.analyze(path, text));
      } on LinkException catch (e) {
        throw WorkerException('worker_unavailable', e.message);
      }
    }
    final worker = ref.read(workerClientProvider);
    if (worker == null) {
      throw const WorkerException('worker_unavailable', "Echo's speech worker isn't installed.");
    }
    return TakeAnalysis.fromJson(await worker.call('take.analyze', {'path': path, 'text': text}));
  };
});

final studioControllerProvider = NotifierProvider.autoDispose.family<StudioController, StudioState, String>(StudioController.new);

class StudioController extends Notifier<StudioState> {
  StudioController(this.lessonId);
  final String lessonId;

  static const poll = Duration(milliseconds: 40);

  int _token = 0;
  Timer? _playWatch;
  LearnerProfile? _profile;
  Set<String>? _recurring;

  StudioLesson get lesson => ref.read(studioLessonProvider(lessonId)).requireValue;
  StudioAudio? _audio;

  /// Completes when the lesson audio is in the reference slot.
  Future<void> _ready = Future.value();

  @override
  StudioState build() {
    _audio = ref.watch(studioAudioProvider);
    ref.onDispose(() {
      _token++;
      _playWatch?.cancel();
      final a = _audio;
      if (a != null) {
        _closeTake(a);
        a.stop();
      }
    });
    final l = ref.watch(studioLessonProvider(lessonId)).requireValue;
    final hints = _savedHints();
    final countdownMs = ref.read(sharedPreferencesProvider).getInt(_countdownKey) ?? 1000;
    final zoom = ref.read(sharedPreferencesProvider).getDouble(_zoomKey) ?? 1.0;
    final graphZoom = graphZooms.contains(zoom) ? zoom : 1.0;
    final at = l.resumeSentence.clamp(0, l.sentences.length - 1);
    final myLines = ref.read(sharedPreferencesProvider).getBool(_myLinesKey) ?? false;
    Future(() => _restoreTakes(l)).catchError((Object e) => debugPrint('Echo: reopening takes failed: $e'));
    final load = _audio?.loadReference(l.audioPath);
    if (load == null) return StudioState(sentence: at, hints: hints, countdownMs: countdownMs, graphZoom: graphZoom, showMyLines: myLines);
    _ready = load;
    load.then(
      (_) {
        if (ref.mounted) state = state.copyWith(loadingAudio: false);
      },
      onError: (Object e) {
        if (ref.mounted) state = state.copyWith(loadingAudio: false, notice: "The lesson audio couldn't be loaded: $e");
      },
    );
    return StudioState(sentence: at, loadingAudio: true, hints: hints, countdownMs: countdownMs, graphZoom: graphZoom, showMyLines: myLines);
  }

  Set<Hint> _savedHints() {
    final prefs = ref.read(sharedPreferencesProvider);
    final saved = prefs.getStringList(_hintsKey);
    if (saved == null) return Hint.values.toSet();
    final offered = prefs.getStringList(_hintsOfferedKey) ?? [for (final h in Hint.values) if (h != Hint.syllables) h.name];
    return {
      for (final h in Hint.values)
        if (saved.contains(h.name) || !offered.contains(h.name)) h,
    };
  }

  /// The set H brings back after hiding everything.
  Set<Hint>? _lastHints;

  void setHints(Set<Hint> hints) {
    state = state.copyWith(hints: Set.unmodifiable(hints));
    ref.read(sharedPreferencesProvider)
      ..setStringList(_hintsKey, [for (final h in hints) h.name])
      ..setStringList(_hintsOfferedKey, [for (final h in Hint.values) h.name]);
  }

  void setHint(Hint h, bool on) => setHints(on ? {...state.hints, h} : ({...state.hints}..remove(h)));

  /// H: hide every hint, or bring back the last set (all, if none was kept).
  void toggleHints() {
    if (state.hints.isNotEmpty) {
      _lastHints = state.hints;
      setHints(const {});
    } else {
      setHints(_lastHints ?? Hint.values.toSet());
    }
  }

  // --- units ------------------------------------------------------------------

  StudioSentence get sentence => lesson.sentences[state.sentence];

  /// Build up: last group, then the previous group added, up to the whole sentence.
  List<PracticeUnit> buildSteps([int? sentenceIndex]) {
    final si = sentenceIndex ?? state.sentence;
    final s = lesson.sentences[si];
    return [for (var k = s.groups.length - 1; k >= 0; k--) PracticeUnit(si, s.groups[k].first, s.words.length)];
  }

  PracticeUnit get unit {
    final s = sentence;
    if (state.mode == PracticeMode.buildUp) {
      final steps = buildSteps();
      return steps[state.buildStep.clamp(0, steps.length - 1)];
    }
    final g = state.group;
    if (g == null || g >= s.groups.length) return PracticeUnit(state.sentence, 0, s.words.length);
    return PracticeUnit(state.sentence, s.groups[g].first, s.groups[g].end);
  }

  List<SpokenWord> wordsOf(PracticeUnit u) => lesson.sentences[u.sentence].words.sublist(u.first, u.end);

  /// The group's id when the unit is exactly one group, else the sentence's.
  String segmentIdOf(PracticeUnit u) {
    final s = lesson.sentences[u.sentence];
    for (final g in s.groups) {
      if (g.first == u.first && g.end == u.end) return s.groups.length == 1 ? s.id : g.id;
    }
    return s.id;
  }

  (int, int) spanOf(PracticeUnit u) {
    final w = wordsOf(u);
    return (math.max(0, w.first.startUs - unitLeadUs), w.last.endUs + unitTailUs);
  }

  TakeResult? get latestTake {
    final u = unit;
    for (final t in state.takes.reversed) {
      if (t.unit == u) return t;
    }
    return null;
  }

  // --- selection ----------------------------------------------------------------

  /// Closes an open take whatever state it is in; nothing recorded is fine.
  static void _closeTake(StudioAudio a) {
    try {
      a.stopCapture();
    } catch (_) {}
  }

  void _reset({String? notice}) {
    _token++;
    final a = _audio;
    if (a != null) {
      _closeTake(a);
      a.stop();
    }
    _playWatch?.cancel();
    state = state.copyWith(phase: Phase.ready, countdown: 0, playing: false, notice: notice);
  }

  void selectSentence(int i) {
    if (i < 0 || i >= lesson.sentences.length) return;
    _reset(notice: null);
    state = state.copyWith(sentence: i, group: null, loop: null, buildStep: 0);
    _savePosition(i);
  }

  /// Remembers the sentence, so the lesson reopens where the learner stopped.
  void _savePosition(int i) {
    final db = ref.read(databaseProvider);
    (db.update(db.lessons)..where((l) => l.id.equals(lessonId))).write(LessonsCompanion(lastPositionJson: Value(positionJson(i, lesson.sentences[i].id)))).ignore();
  }

  void selectGroup(int? g) {
    _reset(notice: null);
    state = state.copyWith(group: g, loop: null, buildStep: 0);
  }

  /// ←/→: through the groups, then on to the neighbouring sentence.
  void stepGroup(int delta) {
    final groups = sentence.groups.length;
    final g = state.group;
    if (g == null) {
      if (delta > 0) {
        selectGroup(0);
      } else if (state.sentence > 0) {
        selectSentence(state.sentence - 1);
        selectGroup(lesson.sentences[state.sentence].groups.length - 1);
      }
      return;
    }
    final next = g + delta;
    if (next >= 0 && next < groups) return selectGroup(next);
    if (next >= groups && state.sentence + 1 < lesson.sentences.length) {
      selectSentence(state.sentence + 1);
      selectGroup(0);
    } else if (next < 0) {
      selectGroup(null);
    }
  }

  /// The next or previous sentence; in a conversation, the learner's next
  /// or previous line.
  void stepSentence(int delta) {
    final k = lesson.step(state.sentence, delta);
    if (k != null) selectSentence(k);
  }

  bool canStep(int delta) => lesson.step(state.sentence, delta) != null;

  // --- conversation -------------------------------------------------------------

  /// The other person's lines before the learner's line [sentenceIndex], as
  /// a span of the lesson audio; null when there are none.
  (int, int)? cueSpan([int? sentenceIndex]) {
    final i = sentenceIndex ?? state.sentence;
    // A later sentence of a long answer: the line the whole answer answers.
    final c = lesson.cueOf(lesson.turnOf(i)?.$1 ?? i);
    if (c == null) return null;
    final a = lesson.sentences[c.$1], b = lesson.sentences[c.$2];
    return (math.max(0, a.startUs - unitLeadUs), b.endUs + unitTailUs);
  }

  /// Whether a round starts with the other person's line: the whole line is
  /// practised (not a group, a loop or a build-up step).
  /// Not for a later sentence of a long answer: it follows my own sentence.
  (int, int)? get _roundCue =>
      state.group != null || state.loop != null || state.mode == PracticeMode.buildUp || (lesson.turnOf(state.sentence)?.$1 ?? state.sentence) != state.sentence ? null : cueSpan();

  /// Plays the other person's line before this one.
  void hearCue() {
    final cue = cueSpan();
    if (cue == null || state.busy) return;
    _play([PlayItem(Slot.reference, startUs: cue.$1, endUs: cue.$2)]);
  }

  /// A round in a conversation opens with what the other person says; false
  /// when the learner moved on meanwhile.
  Future<bool> _hearCue(int token) async {
    final cue = _roundCue;
    if (cue == null) return true;
    final a = _audio!;
    final who = lesson.sentences[lesson.cueOf(lesson.turnOf(state.sentence)?.$1 ?? state.sentence)!.$2].turn?.name ?? 'They';
    state = state.copyWith(phase: Phase.preview, notice: '$who speaks');
    try {
      await _ready;
    } catch (_) {
      state = state.copyWith(phase: Phase.ready);
      return false;
    }
    if (token != _token || !ref.mounted) return false;
    a.playPlan([PlayItem(Slot.reference, startUs: cue.$1, endUs: cue.$2)], repeats: 1, gapUs: 0);
    state = state.copyWith(playing: true);
    if (!await _waitUntil(token, () => !a.isPlaying)) return false;
    state = state.copyWith(playing: false);
    return _delay(token, const Duration(milliseconds: 300));
  }

  void setMode(PracticeMode m) {
    _reset(notice: null);
    state = state.copyWith(mode: m, buildStep: 0, loop: null);
  }

  /// A: original -> mine -> both.

  void setRepeats(int n) => state = state.copyWith(repeats: n);

  int _countBeforeRepeat = 1;

  /// The Repeat button: play over and over until stopped, or back to the
  /// count from before. A sentence already playing carries on in the new way.
  void toggleRepeat() {
    if (state.repeats == 0) {
      setRepeats(_countBeforeRepeat);
    } else {
      _countBeforeRepeat = state.repeats;
      setRepeats(0);
    }
    if (state.playing && !state.busy) {
      stop();
      play();
    }
  }

  void setGapMs(int ms) => state = state.copyWith(gapMs: ms.clamp(0, 3000));

  /// One [graphZooms] step out (-1) or in (+1).
  void zoomGraph(int delta) {
    var i = graphZooms.indexOf(state.graphZoom);
    if (i < 0) i = graphZooms.indexOf(1.0);
    setGraphZoom(graphZooms[(i + delta).clamp(0, graphZooms.length - 1)]);
  }

  void setGraphZoom(double z) {
    if (!graphZooms.contains(z) || z == state.graphZoom) return;
    state = state.copyWith(graphZoom: z);
    ref.read(sharedPreferencesProvider).setDouble(_zoomKey, z);
  }

  void setCountdownMs(int ms) {
    state = state.copyWith(countdownMs: ms.clamp(0, 5000));
    ref.read(sharedPreferencesProvider).setInt(_countdownKey, state.countdownMs);
  }

  void setSpeed(double v) {
    final s = (v.clamp(0.5, 1.25) * 100).roundToDouble() / 100;
    _audio?.speed = s;
    state = state.copyWith(speed: s);
  }

  /// [ and ]: through the preset speeds.
  void stepSpeed(int delta) {
    var i = speedChoices.indexWhere((s) => s >= state.speed - 1e-6);
    if (i < 0) i = speedChoices.length - 1;
    setSpeed(speedChoices[(i + delta).clamp(0, speedChoices.length - 1)]);
  }

  /// What Play plays now, in words.
  ({String label, bool narrowed}) playScope() {
    final s = sentence;
    final loop = state.loop;
    if (loop != null) {
      final words = [
        for (final w in s.words)
          if ((w.startUs + w.endUs) ~/ 2 >= loop.$1 && (w.startUs + w.endUs) ~/ 2 <= loop.$2) w.text,
      ];
      final text = words.length <= 3 ? words.join(' ') : '${words.first} … ${words.last}';
      return (label: words.isEmpty ? 'Loop' : 'Loop: ‘$text’', narrowed: true);
    }
    if (state.mode == PracticeMode.buildUp) return (label: 'Build-up step ${state.buildStep + 1}', narrowed: false);
    final g = state.group;
    if (g != null && g < s.groups.length && s.groups.length > 1) {
      return (label: 'Group ${g + 1} of ${s.groups.length}', narrowed: true);
    }
    return (label: 'Whole sentence', narrowed: false);
  }

  /// Back to playing the whole sentence: no loop, no single group.
  void playWholeSentence() {
    state = state.copyWith(loop: null);
    if (state.mode != PracticeMode.buildUp) selectGroup(null);
  }

  void setLoop((int, int)? span) {
    state = state.copyWith(loop: span == null || span.$2 - span.$1 < 40000 ? null : span);
  }

  // --- playback -----------------------------------------------------------------

  void _watchPlayback(PlaySource from) {
    _playWatch?.cancel();
    state = state.copyWith(playing: true, source: from);
    _playWatch = Timer.periodic(poll, (t) {
      if (_audio?.isPlaying ?? false) return;
      t.cancel();
      if (ref.mounted) state = state.copyWith(playing: false);
    });
  }

  /// Plays once the lesson audio (and [takePath], if given) is loaded;
  /// dropped if the learner moved on meanwhile.
  Future<void> _play(List<PlayItem> items, {int repeats = 1, String? takePath, PlaySource? from}) async {
    final a = _audio;
    if (a == null || items.isEmpty) return;
    final token = _token;
    try {
      await _ready;
      if (takePath != null) await a.loadTake(takePath);
    } catch (_) {
      return; // the load error is already shown
    }
    if (token != _token || !ref.mounted) return;
    a.playPlan(items, repeats: repeats, gapUs: state.gapMs * 1000);
    _watchPlayback(from ?? (takePath == null ? PlaySource.original : PlaySource.mine));
  }

  /// Space (original), Shift Space (mine), A (both): play the sentence or
  /// the loop; pressing the one that is playing stops it.
  void togglePlay([PlaySource from = PlaySource.original]) {
    if (state.playing) {
      final same = state.source == from;
      stop();
      if (same) return;
    }
    if (state.busy) return;
    play(from);
  }

  /// The part of [take] that says the reference span [s]–[e], through the
  /// comparison's time map; null when the take can't be lined up.
  (int, int)? takeSpanOf(TakeResult take, int s, int e) {
    final map = take.comparison.timeMap;
    if (map != null && !map.isEmpty) {
      final a = map.refToTake(s), b = map.refToTake(e);
      return b > a ? (math.max(0, a), b) : null;
    }
    final heard = take.content?.heard;
    if (heard == null || heard.isEmpty) return null;
    final shift = heard.first.word.startUs - wordsOf(take.unit).first.startUs;
    return (math.max(0, s + shift), e + shift);
  }

  void play([PlaySource from = PlaySource.original]) {
    if (from == PlaySource.lesson) return togglePlayLesson();
    final a = _audio;
    if (a == null) return;
    final (s, e) = state.loop ?? spanOf(unit);
    final take = latestTake;
    final original = PlayItem(Slot.reference, startUs: s, endUs: e);
    // My take: all of it, or with a loop the same words in it.
    PlayItem? mine;
    if (take != null) {
      final span = state.loop == null ? null : takeSpanOf(take, s, e);
      mine = span == null ? const PlayItem(Slot.take) : PlayItem(Slot.take, startUs: span.$1, endUs: span.$2);
    }
    if (mine == null && from != PlaySource.original) return;
    if (from == PlaySource.together) {
      _playTogether(take!, (s, e), mine!).catchError((Object e) {
        if (ref.mounted) state = state.copyWith(notice: "The two couldn't be played together: $e");
      });
      return;
    }
    final items = switch (from) {
      PlaySource.original => [original],
      PlaySource.mine => [mine!],
      PlaySource.both => [original, mine!],
      PlaySource.together || PlaySource.lesson || PlaySource.conversation => const <PlayItem>[],
    };
    _play(items, repeats: state.repeats, takePath: from == PlaySource.original ? null : take!.path, from: from);
  }

  /// The mix last made for Together: what it was made of, its file, and
  /// where the original starts in it.
  ({String key, String path, int originalAtUs, int refStartUs})? _mix;

  /// Where in the original the Together mix is at [mixUs], for the playhead.
  int? togetherRefUs(int mixUs) {
    final m = _mix;
    if (m == null) return null;
    return m.refStartUs + math.max(0, mixUs - m.originalAtUs);
  }

  /// The original span [span] and my take (all of it, or the part [mine]
  /// covers) at the same time, lined up where the first word starts: made
  /// into one sound and played from the take slot, so speed, repeats and
  /// the gap apply as usual.
  Future<void> _playTogether(TakeResult take, (int, int) span, PlayItem mine) async {
    final a = _audio;
    if (a == null) return;
    final token = _token;
    final (s, e) = span;
    final key = '${take.attemptId}/$s/$e/${mine.startUs}/${mine.endUs}';
    var m = _mix;
    if (m == null || m.key != key || !File(m.path).existsSync()) {
      final takePart = await readWavPart(take.path, startUs: mine.startUs, endUs: mine.endUs > 0 ? mine.endUs : null);
      final ref0 = await readWavPart(lesson.audioPath, startUs: s, endUs: e);
      final original = resample(ref0.samples, ref0.rate, takePart.rate);
      // Line up the first words: a whole take starts with a moment of quiet.
      var originalAtUs = 0, mineAtUs = 0;
      final heard = take.content?.heard;
      if (mine.startUs == 0 && mine.endUs == 0 && heard != null && heard.isNotEmpty) {
        final words = wordsOf(take.unit).where((w) => w.startUs >= s);
        final refOnset = words.isEmpty ? 0 : words.first.startUs - s;
        final d = heard.first.word.startUs - refOnset;
        if (d > 0) {
          originalAtUs = d;
        } else {
          mineAtUs = -d;
        }
      }
      final rate = takePart.rate;
      final mixed = overlay(original, originalAtUs * rate ~/ 1000000, takePart.samples, mineAtUs * rate ~/ 1000000);
      final dir = Directory(p.join(ref.read(appPathsProvider).root.path, 'cache', 'together'))..createSync(recursive: true);
      for (final old in dir.listSync().whereType<File>()) {
        try {
          old.deleteSync();
        } on FileSystemException {
          // In use: removed next time.
        }
      }
      final path = p.join(dir.path, '${DateTime.now().microsecondsSinceEpoch}.wav');
      await File(path).writeAsBytes(wavF32(mixed, rate), flush: true);
      m = _mix = (key: key, path: path, originalAtUs: originalAtUs, refStartUs: s);
    }
    if (token != _token || !ref.mounted) return;
    await _play([const PlayItem(Slot.take)], repeats: state.repeats, takePath: m.path, from: PlaySource.together);
  }

  /// Play lesson: every sentence of the lesson in order, from this one
  /// round to the one before it, and again until stopped. The gap goes
  /// between sentences, and the selection follows what is heard. Pressed
  /// while it plays, it stops.
  void togglePlayLesson() {
    if (state.playing && state.source == PlaySource.lesson) return stop();
    if (state.busy) return;
    final a = _audio;
    final n = lesson.sentences.length;
    if (a == null || n == 0) return;
    final order = <int>[];
    final items = <PlayItem>[];
    for (var k = 0; k < n; k++) {
      final i = (state.sentence + k) % n;
      final words = lesson.sentences[i].words;
      if (words.isEmpty || words.last.endUs <= words.first.startUs) continue;
      order.add(i);
      items.add(PlayItem(Slot.reference, startUs: math.max(0, words.first.startUs - unitLeadUs), endUs: words.last.endUs + unitTailUs));
    }
    if (items.isEmpty) return;
    _reset(notice: null);
    if (state.group != null || state.loop != null) state = state.copyWith(group: null, loop: null, buildStep: 0);
    _play(items, repeats: 0, from: PlaySource.lesson).then((_) {
      if (!ref.mounted || state.source != PlaySource.lesson || !state.playing) return;
      _followLesson(order);
    });
  }

  /// Keeps the selected sentence on the one being heard.
  void _followLesson(List<int> order) {
    _playWatch?.cancel();
    _playWatch = Timer.periodic(poll, (t) {
      final a = _audio;
      if (a == null || !a.isPlaying || !ref.mounted) {
        t.cancel();
        if (ref.mounted) state = state.copyWith(playing: false);
        return;
      }
      final item = a.position().item;
      if (item < 0 || item >= order.length) return;
      final i = order[item];
      if (i != state.sentence) {
        state = state.copyWith(sentence: i, group: null, loop: null, buildStep: 0);
        _savePosition(i);
      }
    });
  }

  void stop() {
    _audio?.stop();
    _playWatch?.cancel();
    state = state.copyWith(playing: false);
  }

  /// Click a word: hear it with a little context.
  void audition(int sentenceIndex, int word, {bool repeat = false}) {
    if (state.busy) return;
    final w = lesson.sentences[sentenceIndex].words[word];
    _play([PlayItem(Slot.reference, startUs: math.max(0, w.startUs - contextUs), endUs: w.endUs + contextUs)], repeats: repeat ? 0 : 1);
  }

  /// Double-click a group: repeat it until stopped.
  void repeatGroup(int g) {
    selectGroup(g);
    final (s, e) = spanOf(unit);
    _play([PlayItem(Slot.reference, startUs: s, endUs: e)], repeats: 0);
  }

  /// Coach "Hear original": the cue's span with context.
  void hearOriginal(Cue cue) {
    if (cue.refEndUs <= cue.refStartUs) return play();
    _play([PlayItem(Slot.reference, startUs: math.max(0, cue.refStartUs - contextUs), endUs: cue.refEndUs + contextUs)]);
  }

  /// Coach "Hear mine": the same words in the latest take.
  void hearMine(Cue cue) {
    final take = latestTake;
    final a = _audio;
    if (take == null || a == null) return;
    final s = cue.takeStartUs, e = cue.takeEndUs;
    _play([s == null || e == null ? const PlayItem(Slot.take) : PlayItem(Slot.take, startUs: math.max(0, s - contextUs), endUs: e + contextUs)], takePath: take.path);
  }

  /// The whole line the latest take was of: the original's, or the take itself.
  void hearWhole({required bool mine}) {
    final take = latestTake;
    if (_audio == null) return;
    if (mine) {
      if (take == null) return;
      _play([const PlayItem(Slot.take)], takePath: take.path);
    } else {
      final (s, e) = spanOf(take?.unit ?? unit);
      _play([PlayItem(Slot.reference, startUs: s, endUs: e)]);
    }
  }

  /// Original then mine, for timing and pace cues.
  void hearBoth(Cue cue) {
    final take = latestTake;
    final a = _audio;
    if (take == null || a == null) return hearOriginal(cue);
    final s = cue.takeStartUs, e = cue.takeEndUs;
    _play(
      [
        PlayItem(Slot.reference, startUs: math.max(0, cue.refStartUs - contextUs), endUs: cue.refEndUs + contextUs),
        s == null || e == null ? const PlayItem(Slot.take) : PlayItem(Slot.take, startUs: math.max(0, s - contextUs), endUs: e + contextUs),
      ],
      takePath: take.path,
      from: PlaySource.both,
    );
  }

  // --- practice flow ------------------------------------------------------------

  /// Enter / Try again: the mode's whole round.
  Future<void> start() async {
    if (_audio == null) return;
    if (state.phase == Phase.capture) return stopRecording();
    if (state.busy) return;
    stop();
    if (state.mode != PracticeMode.listen && !await _micAllowed()) return;
    final token = ++_token;
    switch (state.mode) {
      case PracticeMode.listen:
        final (s, e) = spanOf(unit);
        final whole = spanOf(PracticeUnit(state.sentence, 0, sentence.words.length));
        // Whole sentence once (after the line it answers), then the selected group looped.
        final cue = _roundCue;
        _play([
          if (cue != null) PlayItem(Slot.reference, startUs: cue.$1, endUs: cue.$2),
          PlayItem(Slot.reference, startUs: whole.$1, endUs: whole.$2),
          if (state.group != null) PlayItem(Slot.reference, startUs: s, endUs: e),
        ], repeats: state.group == null ? state.repeats : 1);
      case PracticeMode.echo || PracticeMode.buildUp:
        if (!await _hearCue(token)) return;
        if (!await _preview(token, listens: math.max(1, state.repeats == 0 ? 2 : math.max(state.repeats, 2)))) return;
        await _countdownAndCapture(token);
      case PracticeMode.blindRecall:
        // Role-play: hear the other person, then answer from memory.
        if (!await _hearCue(token)) return;
        await _countdownAndCapture(token);
    }
  }

  /// R: record now (no preview); while recording, stop.
  Future<void> record() async {
    if (_audio == null) return;
    if (state.phase == Phase.capture) return stopRecording();
    if (state.busy) return;
    stop();
    if (!await _micAllowed()) return;
    await _countdownAndCapture(++_token);
  }

  /// On a phone, asks for the microphone the first time; false when refused.
  Future<bool> _micAllowed() async {
    if (await ref.read(micPermissionProvider)()) return true;
    if (ref.mounted) {
      state = state.copyWith(phase: Phase.ready, notice: 'Echo needs the microphone to record you. Allow it in Android Settings › Apps › Echo › Permissions.');
    }
    return false;
  }

  void stopRecording() {
    final a = _audio;
    if (a != null && a.isCapturing) a.stopCapture();
  }

  /// Esc: abandon whatever is running; a take being recorded is discarded.
  void cancel() => _reset(notice: state.phase == Phase.capture ? 'Recording discarded.' : null);

  Future<bool> _waitUntil(int token, bool Function() done) {
    final c = Completer<bool>();
    Timer.periodic(poll, (t) {
      if (token != _token || !ref.mounted) {
        t.cancel();
        c.complete(false);
      } else if (done()) {
        t.cancel();
        c.complete(true);
      }
    });
    return c.future;
  }

  Future<bool> _delay(int token, Duration d) async {
    await Future<void>.delayed(d);
    return token == _token && ref.mounted;
  }

  Future<bool> _preview(int token, {required int listens}) async {
    final a = _audio!;
    final (s, e) = spanOf(unit);
    state = state.copyWith(phase: Phase.preview, notice: 'Listen');
    try {
      await _ready;
    } catch (_) {
      state = state.copyWith(phase: Phase.ready);
      return false;
    }
    if (token != _token || !ref.mounted) return false;
    a.playPlan(
      [PlayItem(Slot.reference, startUs: s, endUs: e)],
      repeats: listens,
      gapUs: state.gapMs * 1000,
    );
    state = state.copyWith(playing: true);
    if (!await _waitUntil(token, () => !a.isPlaying)) return false;
    state = state.copyWith(playing: false);
    return _delay(token, Duration(milliseconds: state.gapMs));
  }

  Future<void> _countdownAndCapture(int token) async {
    final a = _audio!;
    // Half-second beats (a 3 s countdown counts whole seconds).
    final total = state.countdownMs;
    final beats = total <= 0 ? 0 : math.min(3, (total / 500).round().clamp(1, 3));
    for (var beat = beats; beat > 0; beat--) {
      state = state.copyWith(phase: Phase.countdown, countdown: beat, notice: null);
      if (!await _delay(token, Duration(milliseconds: total ~/ beats))) return;
    }
    final target = unit;
    final words = wordsOf(target);
    final maxUs = (words.last.endUs - words.first.startUs) * 3 + 4000000;
    // Until about half the original's speech is heard, a pause is you reading
    // on, not the end of the take.
    final speechUs = words.fold<int>(0, (sum, w) => sum + (w.endUs - w.startUs));
    try {
      a.startCapture(trailingSilenceUs: 700000, expectedSpeechUs: speechUs ~/ 2);
    } catch (e) {
      state = state.copyWith(phase: Phase.ready, countdown: 0, notice: "The microphone didn't start: $e");
      return;
    }
    state = state.copyWith(phase: Phase.capture, countdown: 0, notice: 'Speak now');
    final finished = await _waitUntil(token, () => !a.isCapturing || a.captureElapsedUs > maxUs);
    // Close the take, also when the engine stopped it at the end of speech:
    // until then it can't be read.
    try {
      a.stopCapture();
    } catch (e) {
      if (finished) state = state.copyWith(phase: Phase.ready, notice: "Nothing was recorded. Check the microphone in Settings, then try again.");
      return;
    }
    if (!finished) return;
    await _analyse(token, target);
  }

  /// Never leaves the Studio stuck on "Comparing": any failure ends the round
  /// with a note.
  Future<void> _analyse(int token, PracticeUnit target) async {
    try {
      await _compareTake(token, target);
    } catch (e, stack) {
      debugPrint('Studio: comparing a take failed: $e');
      debugPrintStack(stackTrace: stack);
      if (token == _token && ref.mounted && state.phase == Phase.checking) {
        state = state.copyWith(phase: Phase.ready, notice: "This take couldn't be compared ($e). Try again.");
      }
    }
  }

  /// How [content] and [track] (a take of [target]) compare with the original.
  /// The words of sentences [first]..[last] (one answer of several
  /// sentences), and its thought groups in those words.
  (List<SpokenWord>, List<(int, int)>) answerWords(int first, int last) {
    final words = <SpokenWord>[];
    final groups = <(int, int)>[];
    for (var k = first; k <= last; k++) {
      final s = lesson.sentences[k];
      final at = words.length;
      for (final g in s.groups) {
        groups.add((g.first + at, g.end + at));
      }
      words.addAll(s.words);
    }
    return (words, groups);
  }

  /// With [last], [target] is a whole answer: sentences target.sentence..last.
  Comparison _judge(PracticeUnit target, ProsodyTrack? track, TakeAnalysis? content, {int? last}) {
    if (content == null || track == null) return const Comparison(verdict: Verdict.insufficientEvidence, reason: 'no_speech', coverage: 0);
    final s = lesson.sentences[target.sentence];
    if (last != null && last > target.sentence) {
      final (words, groups) = answerWords(target.sentence, last);
      return compare(
        reference: Utterance(words: words, track: lesson.track(s.speakerId), groups: groups),
        take: track,
        content: content,
      );
    }
    return compare(
      reference: Utterance(
        words: wordsOf(target),
        track: lesson.track(s.speakerId),
        groups: [
          for (final g in s.groups)
            if (g.end > target.first && g.first < target.end) (math.max(g.first, target.first) - target.first, math.min(g.end, target.end) - target.first),
        ],
      ),
      take: track,
      content: content,
    );
  }

  /// Takes kept for each unit when a lesson reopens (the newest ones).
  static const restoredPerUnit = 3;

  /// The learner's earlier takes of this lesson's sentences, wherever they
  /// were made (here, or in a group of saved sentences holding them), back
  /// in the Studio: to hear, to see on the graph, with their coaching.
  Future<void> _restoreTakes(StudioLesson l) async {
    final db = ref.read(databaseProvider);
    final paths = ref.read(appPathsProvider);
    final saved = await loadSavedTakes(db, paths, [for (var i = 0; i < l.sentences.length; i++) l.keyOf(i)]);
    if (saved.isEmpty || !ref.mounted) return;
    _profile ??= await loadLearnerProfile(db);
    _recurring ??= await recurringKinds(db);
    if (!ref.mounted || !identical(lesson, l)) return;
    final byKey = <String, List<int>>{};
    for (var i = 0; i < l.sentences.length; i++) {
      (byKey[l.keyOf(i)] ??= []).add(i);
    }
    final perUnit = <PracticeUnit, List<SavedTake>>{};
    for (final t in saved) {
      for (final i in byKey[t.sentenceKey] ?? const <int>[]) {
        final n = l.sentences[i].words.length;
        final first = t.wordFirst ?? 0, end = t.wordEnd ?? n;
        if (first < 0 || end > n || end <= first) continue;
        (perUnit[PracticeUnit(i, first, end)] ??= []).add(t);
      }
    }
    final restored = <TakeResult>[];
    final known = {for (final t in state.takes) t.attemptId};
    for (final MapEntry(key: unit, value: takes) in perUnit.entries) {
      final keep = takes.length > restoredPerUnit ? takes.sublist(takes.length - restoredPerUnit) : takes;
      for (final (k, t) in keep.indexed) {
        if (known.contains(t.attemptId)) continue;
        final track = t.track(_profile!.baselineHz ?? _medianOf(t.pitch?.$2) ?? 150);
        final content = t.content;
        final comparison = track == null || content == null
            ? Comparison(verdict: Verdict.insufficientEvidence, reason: t.status == 'interrupted' ? 'no_voice' : 'no_speech', coverage: 0)
            : _judge(unit, track, content);
        restored.add(
          TakeResult(
            attemptId: t.attemptId,
            unit: unit,
            path: t.path,
            track: track,
            content: content,
            comparison: comparison,
            coaching: coach(comparison, words: [for (final w in wordsOf(unit)) w.text], goal: _profile!.goal, recurring: _recurring!, variant: k, approximate: content?.approximate ?? false),
            quality: null,
            mode: PracticeMode.values.firstWhere((m) => m.dbName == t.mode, orElse: () => PracticeMode.echo),
          ),
        );
      }
    }
    if (restored.isEmpty || !ref.mounted) return;
    state = state.copyWith(takes: [...restored, ...state.takes]);
  }

  static double? _medianOf(Float32List? hz) {
    if (hz == null) return null;
    final voiced = [
      for (final v in hz)
        if (v > 0) v,
    ]..sort();
    return voiced.isEmpty ? null : voiced[voiced.length ~/ 2];
  }

  Future<void> _compareTake(int token, PracticeUnit target) async {
    state = state.copyWith(phase: Phase.checking, notice: 'Comparing…');
    final captured = await _captureTake(token);
    if (captured == null) return;
    final result = await _judgeTake(token, captured, target, mode: state.mode, variant: state.takes.where((t) => t.unit == target).length);
    if (result == null) return;

    var buildStep = state.buildStep;
    String? notice;
    if (state.mode == PracticeMode.buildUp && result.coaching.primary.positive && buildStep + 1 < buildSteps(target.sentence).length) {
      buildStep++;
      notice = 'Matched. Next: add the group before it.';
    }
    state = state.copyWith(phase: Phase.coach, takes: [...state.takes, result], buildStep: buildStep, notice: notice);
  }

  /// Saves the take just recorded and measures its sound (pitch, loudness,
  /// where speech starts and ends): what needs the take slot, before the
  /// next take can be recorded. Null when the learner moved on meanwhile.
  Future<CapturedTake?> _captureTake(int token) async {
    final a = _audio!;
    final db = ref.read(databaseProvider);
    final paths = ref.read(appPathsProvider);
    _profile ??= await loadLearnerProfile(db);
    _recurring ??= await recurringKinds(db);
    if (token != _token || !ref.mounted) return null;

    final attemptId = const Uuid().v4();
    paths.takes.createSync(recursive: true);
    final path = p.join(paths.takes.path, '$attemptId.wav');
    final quality = a.takeQuality();
    a.saveTake(path);
    final status = attemptStatus(quality);
    final analysis = status == 'no_speech' || status == 'interrupted' ? null : await a.analyzeTake();
    if (token != _token || !ref.mounted) return null;
    return CapturedTake(attemptId: attemptId, path: path, quality: quality, status: status, analysis: analysis);
  }

  /// What was said in [c] (a take of [target]) and how it compares with the
  /// original, coached and saved. Needs the speech worker, not the take
  /// slot: a conversation goes on while this runs. Null when the learner
  /// moved on meanwhile.
  ///
  /// With [last], [target] is a whole answer of several sentences
  /// (target.sentence..last): judged as one, and kept without a sentence of
  /// its own (it is none of them alone).
  Future<TakeResult?> _judgeTake(int token, CapturedTake c, PracticeUnit target, {required PracticeMode mode, String? dbMode, required int variant, int? last}) async {
    final db = ref.read(databaseProvider);
    final paths = ref.read(appPathsProvider);
    final whole = last != null && last > target.sentence;
    final words = whole ? answerWords(target.sentence, last).$1 : wordsOf(target);
    final texts = [for (final w in words) w.text];
    ProsodyTrack? track;
    TakeAnalysis? content;
    Comparison comparison;
    final analysis = c.analysis;
    if (analysis == null) {
      comparison = Comparison(verdict: Verdict.insufficientEvidence, reason: c.status == 'no_speech' ? 'no_speech' : 'no_voice', coverage: 0);
    } else {
      final pitch = analysis.pitch;
      track = ProsodyTrack(
        hopUs: pitch.hopUs,
        hz: pitch.hz,
        confidence: pitch.confidence,
        intensityDb: analysis.intensityDb,
        baselineHz: _profile!.baselineHz ?? (pitch.medianHz > 0 ? pitch.medianHz : 150),
      );
      try {
        content = await ref.read(takeAnalyzerProvider)(c.path, texts.join(' ')).timeout(const Duration(seconds: 60));
      } on Exception catch (e) {
        if (e is! WorkerException && e is! TimeoutException) rethrow;
        final s0 = analysis.speechStartUs, s1 = analysis.speechEndUs;
        content = s0 == null || s1 == null || s1 <= s0 ? null : TakeAnalysis.approximate(words, s0, s1);
      }
      if (token != _token || !ref.mounted) return null;
      comparison = _judge(target, track, content, last: last);
    }

    final coaching = coach(comparison, words: texts, goal: _profile!.goal, recurring: _recurring!, variant: variant, approximate: content?.approximate ?? false);
    final result = TakeResult(attemptId: c.attemptId, unit: target, path: c.path, track: track, content: content, comparison: comparison, coaching: coaching, quality: c.quality, mode: mode);
    try {
      await saveAttempt(
        db,
        paths,
        attemptId: c.attemptId,
        segmentId: segmentIdOf(target),
        revisionId: lesson.revisionId,
        mode: dbMode ?? mode.dbName,
        speed: state.speed,
        takePath: c.path,
        quality: c.quality,
        comparison: comparison,
        coaching: coaching,
        now: ref.read(clockProvider)(),
        sentenceKey: whole ? null : lesson.keyOf(target.sentence),
        wordFirst: whole ? null : target.first,
        wordEnd: whole ? null : target.end,
        analysisJson: takeAnalysisJson(content, track),
      );
    } catch (e) {
      debugPrint('Echo: saving the take failed: $e');
    }
    if (token != _token || !ref.mounted) return null;
    return result;
  }

  // --- mock conversation ----------------------------------------------------------

  /// How long the learner may pause before an answer counts as finished.
  static const answerSilenceUs = 1200000;

  /// From the end of their line to the start of recording the answer.
  static const answerLeadUs = 150000;

  /// The last whole-conversation recording: what it was made of, its file.
  ({String key, String path})? _conversationMix;

  /// From the report: the whole conversation as it went, their lines from
  /// the lesson and my answers from my takes, one after the other. Pressed
  /// while it plays, it stops.
  Future<void> togglePlayConversation() async {
    if (state.playing && state.source == PlaySource.conversation) return stop();
    final c = state.conversation;
    final a = _audio;
    if (c == null || !c.done || a == null) return;
    stop();
    final token = _token;
    final l = lesson;
    final pieces = <(String, int, int?)>[];
    for (var i = 0; i < l.sentences.length;) {
      final s = l.sentences[i];
      if (!s.mine) {
        var j = i;
        while (j + 1 < l.sentences.length && !l.sentences[j + 1].mine) {
          j++;
        }
        pieces.add((l.audioPath, math.max(0, s.words.first.startUs - unitLeadUs), l.sentences[j].words.last.endUs + unitTailUs));
        i = j + 1;
        continue;
      }
      final ans = c.answers[i];
      final t = ans?.take;
      if (ans != null && t != null && !ans.missed) {
        // Just my speech: not the moment before I started, nor the pause that ended it.
        final r = ans.responseUs, d = ans.speechUs;
        final start = r == null ? 0 : math.max(0, r - answerLeadUs - 120000);
        final end = r == null || d == null ? null : r - answerLeadUs + d + 250000;
        pieces.add((t.path, start, end));
      }
      // One answer for all the sentences of a long turn.
      i = (l.turnOf(i)?.$2 ?? i) + 1;
    }
    if (pieces.isEmpty) return;
    final key = [for (final (path, s, e) in pieces) '$path/$s/$e'].join('|');
    var m = _conversationMix;
    if (m == null || m.key != key || !File(m.path).existsSync()) {
      state = state.copyWith(notice: 'Putting the conversation together…');
      try {
        const rate = 48000;
        final parts = <Float32List>[];
        for (final (path, s, e) in pieces) {
          final pcm = await readWavPart(path, startUs: s, endUs: e);
          parts.add(resample(pcm.samples, pcm.rate, rate));
        }
        final joined = joinTurns(parts, rate * 45 ~/ 100);
        final dir = Directory(p.join(ref.read(appPathsProvider).root.path, 'cache', 'conversation'))..createSync(recursive: true);
        for (final old in dir.listSync().whereType<File>()) {
          try {
            old.deleteSync();
          } on FileSystemException {
            // In use: removed next time.
          }
        }
        final path = p.join(dir.path, '${DateTime.now().microsecondsSinceEpoch}.wav');
        await File(path).writeAsBytes(wavF32(joined, rate), flush: true);
        m = _conversationMix = (key: key, path: path);
      } catch (e) {
        if (ref.mounted) state = state.copyWith(notice: "The conversation couldn't be put together: $e");
        return;
      }
      if (!ref.mounted) return;
      state = state.copyWith(notice: null);
    }
    if (token != _token || !ref.mounted || state.conversation?.done != true) return;
    await _play([const PlayItem(Slot.take)], repeats: 1, takePath: m.path, from: PlaySource.conversation);
  }

  /// Mock conversation: the other person's lines play, and the learner
  /// answers each with no script on screen; the next line follows the
  /// answer. Answers are checked while the conversation goes on; at the end
  /// the report shows. Esc ends it.
  Future<void> startConversation() async {
    final l = lesson;
    final a = _audio;
    if (a == null || !l.isConversation || l.myLines.isEmpty) return;
    if (state.busy || (state.conversation?.running ?? false)) return;
    _reset(notice: null);
    if (!await _micAllowed()) return;
    final token = ++_token;
    MockConversation c() => state.conversation!;
    bool alive() => token == _token && ref.mounted && state.conversation != null;
    state = state.copyWith(
      conversation: MockConversation(lines: [for (final t in l.myTurns) t.$1]),
      group: null,
      loop: null,
      buildStep: 0,
      phase: Phase.preview,
    );
    try {
      await _ready;
    } catch (_) {
      if (alive()) state = state.copyWith(conversation: null, phase: Phase.ready);
      return;
    }
    if (!alive()) return;

    Future<bool> hear((int, int) lines, ConversationStep step) async {
      final s = l.sentences[lines.$1], e = l.sentences[lines.$2];
      state = state.copyWith(
        sentence: lines.$2,
        phase: Phase.preview,
        conversation: c().copyWith(step: step, shownUpTo: lines.$2),
      );
      a.playPlan([PlayItem(Slot.reference, startUs: math.max(0, s.words.first.startUs - unitLeadUs), endUs: e.words.last.endUs + unitTailUs)], repeats: 1, gapUs: 0);
      state = state.copyWith(playing: true);
      if (!await _waitUntil(token, () => !a.isPlaying) || !alive()) return false;
      state = state.copyWith(playing: false);
      return true;
    }

    final pending = <Future<void>>[];
    for (final (k, (i, last)) in l.myTurns.indexed) {
      state = state.copyWith(conversation: c().copyWith(at: k));
      final cue = l.cueOf(i);
      if (cue != null) {
        if (!await hear(cue, ConversationStep.theySpeak)) return;
      } else if (k == 0 && i > 0) {
        // Lines before the learner's first that cueOf leaves out (no turn note).
        if (!await hear((0, i - 1), ConversationStep.theySpeak)) return;
      }
      const lead = Duration(microseconds: answerLeadUs);
      if (!await _delay(token, lead) || !alive()) return;

      // The whole answer, however many sentences it has.
      final target = PracticeUnit(i, 0, l.sentences[i].words.length);
      final words = answerWords(i, last).$1;
      final lineUs = words.last.endUs - words.first.startUs;
      final speechUs = words.fold<int>(0, (sum, w) => sum + (w.endUs - w.startUs));
      final maxUs = math.max(lineUs * 3 + 6000000, 15000000);
      try {
        // In your own words a line can start late: until a third of the
        // line's speech is heard, only a long pause ends it.
        a.startCapture(trailingSilenceUs: answerSilenceUs, expectedSpeechUs: speechUs ~/ 3);
      } catch (e) {
        state = state.copyWith(conversation: null, phase: Phase.ready, notice: "The microphone didn't start: $e");
        return;
      }
      _lineSeen = state.showMyLines;
      state = state.copyWith(
        sentence: i,
        phase: Phase.capture,
        conversation: c().copyWith(step: ConversationStep.yourTurn, shownUpTo: last),
      );
      final finished = await _waitUntil(token, () => !a.isCapturing || a.captureElapsedUs > maxUs);
      try {
        a.stopCapture();
      } catch (_) {
        if (!finished || !alive()) return;
        state = state.copyWith(
          conversation: c().withAnswer(ConversationAnswer(sentence: i, missed: true, checking: false, withLine: _lineSeen)),
        );
        continue;
      }
      if (!finished || !alive()) return;
      state = state.copyWith(phase: Phase.checking);
      final captured = await _captureTake(token);
      if (captured == null || !alive()) return;
      final an = captured.analysis;
      final s0 = an?.speechStartUs, s1 = an?.speechEndUs;
      state = state.copyWith(
        conversation: c().withAnswer(
          ConversationAnswer(
            sentence: i,
            responseUs: s0 == null ? null : s0 + lead.inMicroseconds,
            speechUs: s0 == null || s1 == null || s1 <= s0 ? null : s1 - s0,
            missed: an == null,
            withLine: _lineSeen,
          ),
        ),
      );
      // Checked while the conversation goes on.
      pending.add(() async {
        TakeResult? r;
        try {
          r = await _judgeTake(token, captured, target, mode: PracticeMode.blindRecall, dbMode: 'role_play', variant: 0, last: last);
        } catch (e) {
          debugPrint('Echo: checking an answer failed: $e');
        }
        if (!alive()) return;
        final prev = c().answers[i]!;
        state = state.copyWith(
          conversation: c().withAnswer(prev.copyWith(take: r, checking: false)),
          // A one-sentence answer is a take of that sentence, there in the Studio.
          takes: r == null || last > i ? null : [...state.takes, r],
        );
      }());
    }

    final closing = closingLines(l);
    if (closing != null && !await hear(closing, ConversationStep.closing)) return;
    state = state.copyWith(
      phase: Phase.checking,
      conversation: c().copyWith(step: ConversationStep.checking, shownUpTo: l.sentences.length - 1),
    );
    await Future.wait(pending);
    if (!alive()) return;
    state = state.copyWith(
      phase: Phase.ready,
      conversation: c().copyWith(step: ConversationStep.done),
    );
  }

  /// Whether the current answer had the learner's line on screen at any point.
  bool _lineSeen = false;

  /// H in a mock conversation: my lines on screen, or not; remembered.
  void toggleMyLines() {
    final on = !state.showMyLines;
    state = state.copyWith(showMyLines: on);
    if (on && state.conversation?.step == ConversationStep.yourTurn) _lineSeen = true;
    ref.read(sharedPreferencesProvider).setBool(_myLinesKey, on);
  }

  /// Enter while answering: that's my answer.
  void finishAnswer() {
    if (state.conversation?.step == ConversationStep.yourTurn) stopRecording();
  }

  /// Esc: stop the conversation and go back to practising lines. From the
  /// report, the line [sentence] is opened (when given).
  void endConversation({int? sentence}) {
    if (state.conversation == null) return;
    _reset(notice: null);
    final at = sentence ?? (lesson.myLines.contains(state.sentence) ? state.sentence : lesson.myLines.first);
    state = state.copyWith(conversation: null, sentence: at, group: null, loop: null, buildStep: 0);
  }

  /// In the report: my answer to line [sentence], or the original line.
  void hearAnswer(int sentence, {bool original = false}) {
    final a = state.conversation?.answers[sentence];
    if (state.playing) stop();
    if (original || a?.take == null) {
      final w = lesson.sentences[sentence].words;
      _play([PlayItem(Slot.reference, startUs: math.max(0, w.first.startUs - unitLeadUs), endUs: w.last.endUs + unitTailUs)]);
      return;
    }
    _play([const PlayItem(Slot.take)], takePath: a!.take!.path, from: PlaySource.mine);
  }

  /// Ctrl+Z: forget the latest take of this unit.
  Future<void> undoTake() async {
    final take = latestTake;
    if (take == null || state.busy) return;
    stop();
    state = state.copyWith(takes: [...state.takes]..remove(take), phase: Phase.ready, notice: 'Take removed.');
    try {
      await deleteAttempt(ref.read(databaseProvider), ref.read(appPathsProvider), take.attemptId);
    } catch (e) {
      debugPrint('Echo: removing the take failed: $e');
      final f = File(take.path);
      if (f.existsSync()) f.deleteSync();
    }
  }

  /// Continue: next group, then the next sentence.
  void next() {
    if (state.mode == PracticeMode.buildUp) {
      final steps = buildSteps();
      if (state.buildStep + 1 < steps.length) {
        _reset(notice: null);
        state = state.copyWith(buildStep: state.buildStep + 1);
        return;
      }
      return stepSentence(1);
    }
    if (state.group != null && state.group! + 1 < sentence.groups.length) return selectGroup(state.group! + 1);
    stepSentence(1);
  }
}
