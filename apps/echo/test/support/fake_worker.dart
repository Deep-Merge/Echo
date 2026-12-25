import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:echo/platform/worker/worker_client.dart';
import 'package:path/path.dart' as p;

/// A two-speaker, two-sentence lesson as the worker's `segment` stage writes it.
Map<String, dynamic> sampleLesson() {
  Map<String, dynamic> word(String text, double s, double e, {bool uncertain = false, double asr = 0.98}) => {
    'text': text,
    'start': s,
    'end': e,
    'asr_probability': asr,
    'align_score': -0.3,
    'aligned': true,
    'known': true,
    'uncertain': uncertain,
    'phones': [
      {'phone': 'HH', 'start': s, 'end': (s + e) / 2},
      {'phone': 'AY1', 'start': (s + e) / 2, 'end': e},
    ],
    'syllables': [
      {'phones': 'HH AY1', 'start': s, 'end': e, 'stress': 1},
    ],
  };
  final words = [
    word('Good', 0.5, 0.8),
    word('morning,', 0.8, 1.3),
    word('everyone.', 1.4, 2.0),
    word('Shall', 3.0, 3.2),
    word('we', 3.2, 3.35),
    word('start?', 3.35, 3.9, uncertain: true, asr: 0.42),
  ];
  return {
    'pipeline_version': 'd3.1',
    'worker_version': 'test',
    'asr_model': 'whisper-small.en',
    'aligner': 'charsiu-en-fc10ms',
    'source_sha256': 'abc',
    'duration': 4.5,
    'speakers': [
      {'index': 0, 'label': 'Speaker 1'},
      {'index': 1, 'label': 'Speaker 2'},
    ],
    'speaker_method': 'wespeaker-resnet34',
    'sentences': [
      {
        'start': 0.5,
        'end': 2.0,
        'speaker': 0,
        'speaker_confidence': 0.8,
        'text': 'Good morning, everyone.',
        'words': [0, 3],
        'needs_review': false,
        'groups': [
          {
            'start': 0.5,
            'end': 1.3,
            'words': [0, 2],
          },
          {
            'start': 1.4,
            'end': 2.0,
            'words': [2, 3],
          },
        ],
      },
      {
        'start': 3.0,
        'end': 3.9,
        'speaker': 1,
        'speaker_confidence': 0.7,
        'text': 'Shall we start?',
        'words': [3, 6],
        'needs_review': true,
        'groups': [
          {
            'start': 3.0,
            'end': 3.9,
            'words': [3, 6],
          },
        ],
      },
    ],
    'words': words,
    'needs_review': true,
    'uncertain_words': 1,
  };
}

/// What the worker makes of a script: the sample lesson's two sentences as
/// examples of two idioms, spoken by one synthetic voice.
Map<String, dynamic> sampleScriptLesson() {
  final l = sampleLesson();
  final sentences = (l['sentences'] as List).cast<Map<String, dynamic>>();
  for (final (k, s) in sentences.indexed) {
    s['speaker'] = 0;
    s['needs_review'] = false;
    s['note'] = k == 0
        ? {'idiom': 0, 'role': 'example', 'phrase': 'good morning', 'meaning': 'a greeting'}
        : {'idiom': 1, 'role': 'example', 'phrase': 'shall we', 'meaning': 'suggests doing something together'};
  }
  for (final w in (l['words'] as List).cast<Map<String, dynamic>>()) {
    w['uncertain'] = false;
  }
  return {
    ...l,
    'asr_model': 'script',
    'speakers': [
      {'index': 0, 'label': 'Heart (synthetic)', 'synthetic': true, 'voice': 'af_heart'},
    ],
    'speaker_method': 'script',
    'needs_review': false,
    'uncertain_words': 0,
    'script': {'voice': 'af_heart', 'speed': 1.0, 'model': 'kokoro-82m-v1.0'},
  };
}

/// What the worker makes of a conversation: the sample lesson's first
/// sentence said by an interviewer, the second by the learner.
Map<String, dynamic> sampleConversationLesson() {
  final l = sampleScriptLesson();
  final sentences = (l['sentences'] as List).cast<Map<String, dynamic>>();
  for (final (k, s) in sentences.indexed) {
    s['speaker'] = k;
    s['note'] = {'kind': 'turn', 'turn': k, 'speaker': k, 'name': k == 0 ? 'Interviewer' : 'You', 'me': k == 1};
  }
  return {
    ...l,
    'speakers': [
      {'index': 0, 'label': 'Interviewer', 'synthetic': true, 'voice': 'af_heart', 'me': false},
      {'index': 1, 'label': 'You', 'synthetic': true, 'voice': 'am_michael', 'me': true},
    ],
    'script': {'voice': 'am_michael', 'speed': 1.0, 'model': 'kokoro-82m-v1.0'},
  };
}

/// A conversation whose answer has two sentences: the interviewer's line,
/// then the learner's turn voiced as "Shall we start?" and "Let us begin now."
Map<String, dynamic> sampleLongAnswerLesson() {
  final l = sampleConversationLesson();
  final words = <Map<String, dynamic>>[...(l['words'] as List).cast<Map<String, dynamic>>()];
  l['words'] = words;
  Map<String, dynamic> word(String text, double s, double e) => {...words.first, 'text': text, 'start': s, 'end': e};
  final at = words.length;
  words.addAll([word('Let', 3.95, 4.05), word('us', 4.05, 4.15), word('begin', 4.15, 4.3), word('now.', 4.3, 4.45)]);
  final sentences = <Map<String, dynamic>>[...(l['sentences'] as List).cast<Map<String, dynamic>>()];
  l['sentences'] = sentences;
  sentences[1]['note'] = {'kind': 'turn', 'turn': 1, 'speaker': 1, 'name': 'You', 'me': true, 'part': 0, 'parts': 2};
  sentences.add({
    'start': 3.95,
    'end': 4.45,
    'speaker': 1,
    'speaker_confidence': 0.7,
    'text': 'Let us begin now.',
    'words': [at, at + 4],
    'needs_review': false,
    'groups': [
      {
        'start': 3.95,
        'end': 4.45,
        'words': [at, at + 4],
      },
    ],
    'note': {'kind': 'turn', 'turn': 1, 'speaker': 1, 'name': 'You', 'me': true, 'part': 1, 'parts': 2},
  });
  return l;
}

/// Bytes of an "ECHOFT01" feature file: [frames] frames of 10 ms; speaker 1
/// (0-2.5 s) at 200 Hz, speaker 2 at 110 Hz.
Uint8List sampleFeatureBytes({int frames = 450, double Function(int frame)? semitones}) {
  final b = BytesBuilder();
  final head = ByteData(40); // magic, frames, 0, hop, median, range, level, 0
  for (var i = 0; i < 8; i++) {
    head.setUint8(i, 'ECHOFT01'.codeUnitAt(i));
  }
  head.setInt32(8, frames, Endian.little);
  head.setFloat64(16, 0.01, Endian.little);
  head.setFloat32(24, 150, Endian.little);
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

  b.add(arr((i) => i < 250 ? 200 : 110).buffer.asUint8List());
  b.add(arr((i) => 0.9).buffer.asUint8List());
  b.add(arr(semitones ?? (i) => 0).buffer.asUint8List());
  b.add(arr((i) => -20).buffer.asUint8List());
  return b.toBytes();
}

/// A worker that runs `lesson.stage` by writing the files the real one does.
class ScriptedWorker implements WorkerTransport {
  ScriptedWorker({this.hangOn, this.crashOn}) {
    _out = StreamController<String>.broadcast(onListen: () => scheduleMicrotask(() => _emit({'event': 'ready'})));
  }

  /// Never answer this stage (simulates the app being killed mid-step).
  final String? hangOn;

  /// Exit (as if the process died) when this stage starts.
  final String? crashOn;

  late final StreamController<String> _out;
  final _exit = Completer<int>();
  static final calls = <String>[];

  /// The script the last `synthesize` stage was given.
  static Map<String, dynamic>? lastScript;

  /// The worker's model registry (evaluation-only entries are hidden by the app).
  static const models = [
    {'id': 'whisper-small.en', 'bytes': 0, 'size': 487600000, 'license': 'MIT', 'purpose': 'Transcription (English, fast)', 'role': 'required'},
    {'id': 'whisper-medium.en', 'bytes': 0, 'size': 1530000000, 'license': 'MIT', 'purpose': 'Transcription (English, more accurate, slower)', 'role': 'evaluation'},
    {'id': 'charsiu-en-fc10ms', 'bytes': 0, 'size': 377641832, 'license': 'MIT', 'purpose': 'Word and sound timing (forced alignment)', 'role': 'required'},
    {'id': 'wespeaker-resnet34', 'bytes': 0, 'size': 26530309, 'license': 'CC-BY-4.0', 'purpose': 'Telling speakers apart', 'role': 'optional'},
    {'id': 'wav2vec2-base-960h', 'bytes': 0, 'size': 377911891, 'license': 'Apache-2.0', 'purpose': 'Letter timing (alternative aligner, evaluation only)', 'role': 'evaluation'},
  ];
  static final installedModels = <String>{'whisper-small.en', 'charsiu-en-fc10ms', 'wespeaker-resnet34'};

  /// `media.extract_audio` fails (a codec Matroska can't hold, say).
  static bool extractFails = false;

  /// What `media.probe` answers.
  static Map<String, dynamic> probeResult = {'duration': 754.2, 'sample_rate': 44100, 'channels': 2, 'codec': 'aac', 'has_video': false, 'format': 'mov,mp4,m4a,3gp,3g2,mj2'};

  void _emit(Map<String, dynamic> m) {
    if (!_out.isClosed) _out.add(jsonEncode(m));
  }

  @override
  Stream<String> get lines => _out.stream;
  @override
  Future<int> get exitCode => _exit.future;
  @override
  void kill() => _die(-1);

  void _die(int code) {
    if (!_exit.isCompleted) _exit.complete(code);
    _out.close();
  }

  @override
  void send(String line) {
    final msg = jsonDecode(line) as Map<String, dynamic>;
    final id = msg['id'];
    final params = (msg['params'] as Map?)?.cast<String, dynamic>() ?? {};
    if (msg['method'] == 'shutdown') return _die(0);
    if (msg['method'] == 'cancel') {
      return _emit({
        'id': params['id'],
        'error': {'code': 'cancelled', 'message': 'Cancelled.'},
      });
    }
    if (msg['method'] == 'models.list') {
      return _emit({
        'id': id,
        'result': {
          'models': [
            for (final m in models) {...m, 'state': installedModels.contains(m['id']) ? 'installed' : 'missing'},
          ],
        },
      });
    }
    if (msg['method'] == 'models.download') {
      final model = params['model'] as String;
      calls.add('download $model');
      _emit({'id': id, 'event': 'progress', 'stage': 'download', 'fraction': 0.5});
      installedModels.add(model);
      return _emit({
        'id': id,
        'result': {'id': model, 'state': 'installed'},
      });
    }
    if (msg['method'] == 'models.remove') {
      installedModels.remove(params['model']);
      return _emit({'id': id, 'result': {}});
    }
    if (msg['method'] == 'media.extract_audio') {
      calls.add('extract_audio');
      if (extractFails)
        return _emit({
          'id': id,
          'error': {'code': 'decode_failed', 'message': "Echo can't read this file."},
        });
      // The "audio track": the first quarter of the file.
      final bytes = File(params['path'] as String).readAsBytesSync();
      File(params['dest'] as String).writeAsBytesSync(bytes.sublist(0, bytes.length ~/ 4));
      return _emit({
        'id': id,
        'result': {'path': params['dest'], 'bytes': bytes.length ~/ 4},
      });
    }
    if (msg['method'] == 'media.probe') {
      calls.add('probe');
      return _emit({'id': id, 'result': probeResult});
    }
    if (msg['method'] != 'lesson.stage') return _emit({'id': id, 'result': {}});
    final stage = params['stage'] as String;
    calls.add(stage);
    if (stage == crashOn) return _die(1);
    _emit({'id': id, 'event': 'progress', 'stage': stage, 'fraction': 0.5});
    if (stage == hangOn) return;
    final dir = Directory(params['job_dir'] as String)..createSync(recursive: true);
    void write(String name, Object data) => File(p.join(dir.path, name)).writeAsStringSync(jsonEncode(data));
    final script = File(p.join(dir.path, 'script.json')).existsSync();
    switch (stage) {
      case 'synthesize':
        lastScript = (params['script'] as Map).cast<String, dynamic>();
        File(p.join(dir.path, 'synth.wav')).writeAsBytesSync(List.generate(2048, (i) => (i * 7) % 256));
        write('script.json', {'voice': lastScript!['voice'], 'lines': []});
        _emit({
          'id': id,
          'result': {'lines': 2, 'voice': lastScript!['voice']},
        });
      case 'prepare':
        File(p.join(dir.path, 'audio.wav')).writeAsBytesSync([0, 1, 2]);
        _emit({
          'id': id,
          'result': {'decoded_seconds': 4.5, 'channels': 2, 'sample_rate': 44100},
        });
      case 'transcribe':
        write('transcript.json', {'model': 'whisper-small.en', 'segments': []});
        _emit({
          'id': id,
          'result': {'segments': 2, 'words': 6},
        });
      case 'align':
        write('aligned.json', {'sentences': [], 'words': []});
        _emit({
          'id': id,
          'result': {'sentences': 2, 'words': 6},
        });
      case 'speakers':
        write('speakers.json', {'count': 2});
        _emit({
          'id': id,
          'result': {'speakers': 2},
        });
      case 'segment':
        write('lesson.json', !script ? sampleLesson() : (lastScript?['kind'] == 'conversation' ? sampleConversationLesson() : sampleScriptLesson()));
        _emit({
          'id': id,
          'result': {'needs_review': true, 'sentences': 2},
        });
    }
  }
}
