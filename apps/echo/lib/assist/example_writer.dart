// Example sentences for an idiom, written by Claude (the Anthropic API).
//
// Only the phrase, its meaning, the lesson title and the examples already
// written are sent; nothing from recordings or practice. The key is kept in
// the system's secure storage (Windows Credential Manager) and is only ever
// sent to api.anthropic.com. On a phone the PC writes them (link /suggest),
// so the key stays on the PC.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../link/phone_link.dart';
import '../platform/device.dart';

const claudeModel = 'claude-opus-5-5';
const _apiVersion = '2026-10-21';
final _endpoint = Uri.parse('https://api.anthropic.com/v1/messages');

/// What Claude suggests for one idiom.
@immutable
class Suggestion {
  const Suggestion({required this.meaning, required this.examples});

  factory Suggestion.fromJson(Map<String, dynamic> j) => Suggestion(
        meaning: (j['meaning'] as String? ?? '').trim(),
        examples: [for (final e in (j['examples'] as List? ?? const [])) if ('$e'.trim().isNotEmpty) '$e'.trim()],
      );

  final String meaning;
  final List<String> examples;

  Map<String, dynamic> toJson() => {'meaning': meaning, 'examples': examples};
}

/// Why no suggestion came back, said so the learner knows what to do.
class SuggestException implements Exception {
  const SuggestException(this.message, {this.needsKey = false});
  final String message;

  /// Fixed by adding or changing the API key in Settings.
  final bool needsKey;

  @override
  String toString() => message;
}

/// One HTTP POST: (status, body). Swapped out in tests.
typedef PostJson = Future<(int, String)> Function(Uri url, Map<String, String> headers, String body);

Future<(int, String)> _post(Uri url, Map<String, String> headers, String body) async {
  final http = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final req = await http.postUrl(url);
    headers.forEach(req.headers.set);
    req.add(utf8.encode(body));
    final res = await req.close().timeout(const Duration(seconds: 90));
    return (res.statusCode, await utf8.decodeStream(res));
  } finally {
    http.close(force: true);
  }
}

const _system = '''
You help an adult learner of American English prepare for job interviews and workplace conversations. For an idiom or phrase, you write example sentences the learner will practise saying aloud.

Each example sentence:
- uses the phrase, exactly or in a natural form of it (touch base -> touched base);
- is something a candidate or colleague would really say, in a natural, professional American register;
- is one sentence of 8 to 20 words, easy to say in one breath, with no quotation marks or labels;
- differs from the others and from the learner's own examples in situation and tense.

The meaning, when asked for, is a plain-English gloss of at most six words, lower case, no full stop.''';

Map<String, dynamic> _schema = {
  'type': 'object',
  'properties': {
    'meaning': {'type': 'string'},
    'examples': {
      'type': 'array',
      'items': {'type': 'string'},
    },
  },
  'required': ['meaning', 'examples'],
  'additionalProperties': false,
};

/// The request body for [phrase]; public for tests.
Map<String, dynamic> suggestRequest({
  required String phrase,
  String meaning = '',
  String topic = '',
  List<String> existing = const [],
  int count = 3,
}) {
  final ask = StringBuffer('Phrase: $phrase\n');
  if (meaning.trim().isNotEmpty) ask.writeln('Its meaning: ${meaning.trim()}');
  if (topic.trim().isNotEmpty) ask.writeln('Lesson: ${topic.trim()}');
  if (existing.isNotEmpty) ask.writeln("The learner's own examples (don't repeat them):\n${existing.map((e) => '- $e').join('\n')}");
  ask.write('\nWrite $count new example sentences. '
      '${meaning.trim().isEmpty ? 'Also give the meaning.' : 'Return the meaning given above unchanged.'}');
  return {
    'model': claudeModel,
    'max_tokens': 4000,
    'system': _system,
    'messages': [
      {'role': 'user', 'content': ask.toString()},
    ],
    'output_config': {
      'effort': 'low',
      'format': {'type': 'json_schema', 'schema': _schema},
    },
  };
}

/// Asks Claude for examples of [phrase]. Throws [SuggestException].
Future<Suggestion> suggestExamples({
  required String apiKey,
  required String phrase,
  String meaning = '',
  String topic = '',
  List<String> existing = const [],
  int count = 3,
  PostJson post = _post,
}) async {
  if (apiKey.trim().isEmpty) {
    throw const SuggestException('Add your Anthropic API key in Settings › Writing help first.', needsKey: true);
  }
  final int status;
  final String body;
  try {
    (status, body) = await post(
      _endpoint,
      {
        'x-api-key': apiKey.trim(),
        'anthropic-version': _apiVersion,
        'content-type': 'application/json',
      },
      jsonEncode(suggestRequest(phrase: phrase, meaning: meaning, topic: topic, existing: existing, count: count)),
    );
  } on SocketException {
    throw const SuggestException("Claude can't be reached. Check the internet connection.");
  } on TimeoutException {
    throw const SuggestException('Claude took too long to answer. Try again.');
  } on HttpException {
    throw const SuggestException("Claude can't be reached. Check the internet connection.");
  }
  if (status != 200) {
    String? detail;
    try {
      detail = ((jsonDecode(body) as Map)['error'] as Map?)?['message'] as String?;
    } on Object {
      detail = null;
    }
    throw switch (status) {
      401 || 403 => const SuggestException('The Anthropic API key was refused. Check it in Settings › Writing help.', needsKey: true),
      429 || 529 || 503 => const SuggestException('Claude is busy right now. Try again in a minute.'),
      _ => SuggestException('Claude could not answer ($status)${detail == null ? '' : ': $detail'}.'),
    };
  }
  final Map<String, dynamic> reply;
  try {
    reply = (jsonDecode(body) as Map).cast<String, dynamic>();
  } on Object {
    throw const SuggestException('Claude sent an answer Echo could not read. Try again.');
  }
  if (reply['stop_reason'] == 'refusal') throw const SuggestException('Claude declined to write examples for this phrase.');
  if (reply['stop_reason'] == 'max_tokens') throw const SuggestException('Claude ran out of room. Try again.');
  final text = [
    for (final block in (reply['content'] as List? ?? const []))
      if (block is Map && block['type'] == 'text') block['text'] as String,
  ].firstOrNull;
  try {
    final s = Suggestion.fromJson((jsonDecode(text ?? '') as Map).cast<String, dynamic>());
    if (s.examples.isEmpty) throw const FormatException('no examples');
    return s;
  } on Object {
    throw const SuggestException('Claude sent an answer Echo could not read. Try again.');
  }
}

// --------------------------------------------------------------- the key ---

const _keyName = 'anthropic.apiKey';

/// The Anthropic API key: kept in secure storage, else ANTHROPIC_API_KEY.
class ApiKey extends AsyncNotifier<String?> {
  FlutterSecureStorage get _store => const FlutterSecureStorage();

  @override
  Future<String?> build() async {
    try {
      final saved = await _store.read(key: _keyName);
      if (saved != null && saved.isNotEmpty) return saved;
    } on Object catch (e) {
      debugPrint('Secure storage unavailable: $e');
    }
    final env = Platform.environment['ANTHROPIC_API_KEY'];
    return env == null || env.isEmpty ? null : env;
  }

  Future<void> save(String key) async {
    final k = key.trim();
    if (k.isEmpty) {
      await _store.delete(key: _keyName);
    } else {
      await _store.write(key: _keyName, value: k);
    }
    ref.invalidateSelf();
    await future;
  }
}

final apiKeyProvider = AsyncNotifierProvider<ApiKey, String?>(ApiKey.new);

/// Writes examples for one idiom; on a phone, through the PC (see
/// phone_link.dart). Overridden in tests.
typedef ExampleWriter = Future<Suggestion> Function({
  required String phrase,
  String meaning,
  String topic,
  List<String> existing,
});

final exampleWriterProvider = Provider<ExampleWriter>((ref) {
  return ({required String phrase, String meaning = '', String topic = '', List<String> existing = const []}) async {
    if (ref.read(isPhoneProvider)) {
      return ref.read(phoneLinkProvider.notifier).suggest(phrase: phrase, meaning: meaning, topic: topic, existing: existing);
    }
    return suggestExamples(apiKey: await ref.read(apiKeyProvider.future) ?? '', phrase: phrase, meaning: meaning, topic: topic, existing: existing);
  };
});

/// A key shown safely: its start and last four characters.
String maskKey(String key) => key.length <= 12 ? '••••' : '${key.substring(0, 7)}…${key.substring(key.length - 4)}';
