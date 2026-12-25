import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:echo/data/db/database.dart';
import 'package:echo/data/lessons/conversation.dart';
import 'package:echo/data/lessons/idiom_set.dart';
import 'package:echo/data/lessons/lesson_import.dart';
import 'package:echo/platform/studio_audio.dart';
import 'package:echo/practice/prosody.dart';
import 'package:echo/practice/take_analysis.dart';
import 'package:echo_native/echo_native.dart';
import 'package:path/path.dart' as p;

import 'fake_worker.dart';
import 'golden_support.dart';

/// Pitch of the sample lesson's reference, per 10 ms frame: "Good" level,
/// "morning," rising, "everyone." falling; "Shall we start?" rising. Hz 0
/// between words.
double sampleRefHz(int frame) {
  final t = frame / 100;
  double glide(double s, double e, double a, double b) => a + (b - a) * ((t - s) / (e - s));
  if (t >= 0.5 && t < 0.8) return 200;
  if (t >= 0.8 && t < 1.3) return glide(0.8, 1.3, 190, 250);
  if (t >= 1.4 && t < 2.0) return glide(1.4, 2.0, 240, 170);
  if (t >= 3.0 && t < 3.35) return 110;
  if (t >= 3.35 && t < 3.9) return glide(3.35, 3.9, 105, 140);
  return 0;
}

Uint8List studioFeatureBytes({int frames = 450}) {
  final b = BytesBuilder();
  final head = ByteData(40);
  for (var i = 0; i < 8; i++) {
    head.setUint8(i, 'ECHOFT01'.codeUnitAt(i));
  }
  head.setInt32(8, frames, Endian.little);
  head.setFloat64(16, 0.01, Endian.little);
  head.setFloat32(24, 180, Endian.little);
  head.setFloat32(28, 6, Endian.little);
  head.setFloat32(32, -25, Endian.little);
  b.add(head.buffer.asUint8List());
  ByteData arr(double Function(int) f) {
    final d = ByteData(frames * 4);
    for (var i = 0; i < frames; i++) {
      d.setFloat32(i * 4, f(i), Endian.little);
    }
    return d;
  }

  b.add(arr(sampleRefHz).buffer.asUint8List());
  b.add(arr((i) => sampleRefHz(i) > 0 ? 0.9 : 0.1).buffer.asUint8List());
  b.add(arr((i) => sampleRefHz(i) > 0 ? 12 * math.log(sampleRefHz(i) / 180) / math.ln2 : double.nan).buffer.asUint8List());
  b.add(arr((i) => sampleRefHz(i) > 0 ? -20 : -70).buffer.asUint8List());
  return b.toBytes();
}

/// Lesson L1 ("Good morning, everyone." / "Shall we start?") ready to practice.
/// With [idioms], the same audio as an idiom lesson ("good morning" and its
/// example, spoken by a synthetic voice). With [conversation], a role-play:
/// an interviewer says the first line, the learner ("You") the second.
Future<void> seedStudioLesson(TestData d, {String id = 'L1', String title = 'Morning stand-up', bool idioms = false, bool conversation = false, bool longAnswer = false}) async {
  conversation = conversation || longAnswer;
  final db = d.db;
  final now = DateTime.utc(2026, 12, 17);
  await db.into(db.lessons).insert(LessonsCompanion.insert(
        id: id,
        title: title,
        sourceType: conversation ? 'script' : 'audio',
        tagsJson: Value(conversation ? '["Conversation"]' : '[]'),
        status: const Value('preparing'),
        createdAt: now,
      ));
  await db.into(db.mediaItems).insert(MediaItemsCompanion.insert(
        id: 'M$id',
        relativePath: 'media/$id.wav',
        checksum: id,
        durationUs: 4500000,
        channels: 1,
        sampleRate: 16000,
        origin: 'import',
        createdAt: now,
      ));
  final bytes = studioFeatureBytes();
  File(d.paths.absolute('features/$id.ecft'))
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes);
  await importLessonJson(
    db,
    lessonId: id,
    mediaId: 'M$id',
    lesson: longAnswer
        ? sampleLongAnswerLesson()
        : conversation
            ? sampleConversationLesson()
            : idioms
                ? sampleScriptLesson()
                : (sampleLesson()..['needs_review'] = false),
    script: conversation ? sampleConversation : null,
    features: FeatureFile.parse(bytes),
    featuresPath: 'features/$id.ecft',
    now: now,
  );
  await db.into(db.jobs).insert(JobsCompanion.insert(
        id: 'J$id',
        operation: 'import',
        inputHash: '',
        pipelineVersion: 'd3.1',
        stage: 'done',
        lessonId: Value(id),
        updatedAt: now,
      ));
  final job = d.paths.jobDir('J$id')..createSync(recursive: true);
  File(p.join(job.path, 'audio.wav')).writeAsBytesSync(silentWav(4500000));
}

/// The conversation [sampleConversationLesson] is voiced from.
const sampleConversation = Conversation(
  title: 'Morning stand-up',
  speakers: [
    ConversationSpeaker(name: 'Interviewer', voice: 'af_heart'),
    ConversationSpeaker(name: 'You', voice: 'am_michael', me: true),
  ],
  turns: [ConversationTurn(speaker: 0, text: 'Good morning, everyone.'), ConversationTurn(speaker: 1, text: 'Shall we start?')],
  idioms: [Idiom(phrase: 'shall we', meaning: 'let us begin')],
);

Uint8List silentWav(int durationUs, {int rate = 16000}) {
  final frames = durationUs * rate ~/ 1000000;
  final d = ByteData(44 + frames * 2);
  void s(int at, String v) {
    for (var i = 0; i < 4; i++) {
      d.setUint8(at + i, v.codeUnitAt(i));
    }
  }

  s(0, 'RIFF');
  d.setUint32(4, 36 + frames * 2, Endian.little);
  s(8, 'WAVE');
  s(12, 'fmt ');
  d.setUint32(16, 16, Endian.little);
  d.setUint16(20, 1, Endian.little);
  d.setUint16(22, 1, Endian.little);
  d.setUint32(24, rate, Endian.little);
  d.setUint32(28, rate * 2, Endian.little);
  d.setUint16(32, 2, Endian.little);
  d.setUint16(34, 16, Endian.little);
  s(36, 'data');
  d.setUint32(40, frames * 2, Endian.little);
  return d.buffer.asUint8List();
}

/// The learner's take as the engine would analyse it: [words] (text, start,
/// end in seconds) voiced by [hz] (seconds since take start -> Hz, 0 = silent).
class FakeTake {
  const FakeTake(this.words, this.hz, {this.durationUs = 2500000, this.flags = const {}});
  final List<(String, double, double)> words;
  final double Function(double t) hz;
  final int durationUs;
  final Set<QualityFlag> flags;

  SlotAnalysis analysis() {
    final n = durationUs ~/ 10000;
    final f = Float32List(n), c = Float32List(n), st = Float32List(n), db = Float32List(n);
    for (var i = 0; i < n; i++) {
      f[i] = hz(i / 100);
      c[i] = f[i] > 0 ? 0.9 : 0.1;
      st[i] = f[i] > 0 ? 12 * math.log(f[i] / 120) / math.ln2 : double.nan;
      db[i] = f[i] > 0 ? -22 : -65;
    }
    return SlotAnalysis(
      pitch: PitchTrack(hopUs: 10000, hz: f, confidence: c, semitones: st, medianHz: ProsodyTrack.medianHz(f, c), voicedFraction: 0.6),
      intensityDb: db,
      speechStartUs: words.isEmpty ? null : (words.first.$2 * 1e6).round(),
      speechEndUs: words.isEmpty ? null : (words.last.$3 * 1e6).round(),
      speechLevelDb: -22,
      speakingRate: 3,
      articulationRate: 3.5,
      pitchRangeSt: 5,
      pauses: const [],
      nuclei: const [],
    );
  }

  /// What `take.analyze` would answer for [expected].
  TakeAnalysis content(List<String> expected) {
    final heard = <HeardWord>[];
    final exp = <ExpectedWord>[];
    var j = 0;
    for (var e = 0; e < expected.length; e++) {
      if (j < words.length && _key(words[j].$1) == _key(expected[e])) {
        heard.add(HeardWord(SpokenWord(words[j].$1, (words[j].$2 * 1e6).round(), (words[j].$3 * 1e6).round(), probability: 0.95), WordOp.match, e));
        exp.add(ExpectedWord(expected[e], WordOp.match, j));
        j++;
      } else {
        exp.add(ExpectedWord(expected[e], WordOp.omit, null));
      }
    }
    return TakeAnalysis(durationUs: durationUs, text: words.map((w) => w.$1).join(' '), heard: heard, expected: exp);
  }

  static String _key(String s) => s.toLowerCase().replaceAll(RegExp(r"[^a-z']"), '');
}

/// The Studio's engine seam without audio hardware. Playback and capture end
/// on (fake) timers, so widget tests drive a whole practice round.
class FakeStudioAudio implements StudioAudio {
  FakeStudioAudio({this.take});

  /// What the next capture "records".
  FakeTake? take;
  String? reference;
  String? loadedTake;
  final plans = <(List<PlayItem>, int, int)>[];
  final speeds = <double>[];
  int captures = 0;
  bool _playing = false, _capturing = false;
  Timer? _timer;
  PlayPosition _position = PlayPosition.idle;

  /// How long a whole-take item lasts.
  int takeUs = 2500000;

  List<PlayItem> get lastPlan => plans.last.$1;

  /// Pretends the engine is audible at [us] of [slot].
  void audibleAt(int us, {Slot slot = Slot.reference, int item = 0}) =>
      _position = PlayPosition(PlayState.item, item: item, repeat: 0, slot: slot, positionUs: us);

  @override
  Future<void> loadReference(String path) async => reference = path;

  @override
  void playPlan(List<PlayItem> items, {int repeats = 1, int gapUs = 0}) {
    plans.add((items, repeats, gapUs));
    _timer?.cancel();
    _playing = true;
    if (repeats <= 0) return; // until stopped
    var us = 0;
    for (final i in items) {
      us += i.endUs > i.startUs ? i.endUs - i.startUs : takeUs;
    }
    us = (us * repeats / _speed).round() + gapUs * (repeats - 1);
    _timer = Timer(Duration(microseconds: us), () {
      _playing = false;
      _position = PlayPosition.idle;
    });
  }

  @override
  void stop() {
    _timer?.cancel();
    _playing = false;
    _position = PlayPosition.idle;
  }

  @override
  bool get isPlaying => _playing;

  double _speed = 1;
  @override
  double get speed => _speed;
  @override
  set speed(double v) {
    _speed = v;
    speeds.add(v);
  }

  @override
  PlayPosition position() => _playing ? _position : PlayPosition.idle;

  @override
  void startCapture({int trailingSilenceUs = 700000, int expectedSpeechUs = 0}) {
    stop();
    captures++;
    this.expectedSpeechUs = expectedSpeechUs;
    if (_takeOpen) throw StateError('Already recording.');
    _takeOpen = true;
    _capturing = true;
    _timer = Timer(Duration(microseconds: (take?.durationUs ?? 1000000) + trailingSilenceUs), () => _capturing = false);
  }

  /// What the last capture was told to expect.
  int expectedSpeechUs = 0;

  @override
  void stopCapture() {
    if (!_takeOpen) return;
    _timer?.cancel();
    _capturing = false;
    _takeOpen = false;
  }

  /// Like the engine: after it stops by itself (the timer above), the take
  /// stays open, and can't be read, until [stopCapture].
  bool _takeOpen = false;
  void _readable() {
    if (_takeOpen) throw StateError('Stop recording first.');
  }

  @override
  bool get isCapturing => _capturing;
  @override
  double takeCapturePeak() => 0.4;
  @override
  int get captureElapsedUs => 0;

  @override
  QualityReport takeQuality() {
    _readable();
    return QualityReport(
      peakDbfs: -6,
      clipFraction: 0,
      noiseFloorDb: -60,
      speechLevelDb: -22,
      snrDb: 38,
      dropouts: 0,
      flags: take?.flags ?? {QualityFlag.noSpeech},
    );
  }

  /// Thrown by the next [analyzeTake], once.
  Object? analyzeError;

  @override
  Future<SlotAnalysis> analyzeTake() async {
    _readable();
    final e = analyzeError;
    analyzeError = null;
    if (e != null) throw e;
    return take!.analysis();
  }

  @override
  void saveTake(String path) {
    _readable();
    File(path).writeAsBytesSync(silentWav(take?.durationUs ?? 1000000));
    loadedTake = path;
  }

  @override
  Future<void> loadTake(String path) async => loadedTake = path;
  @override
  int get takeDurationUs => take?.durationUs ?? 0;
}
