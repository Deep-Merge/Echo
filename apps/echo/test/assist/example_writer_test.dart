import 'dart:convert';
import 'dart:io';

import 'package:echo/assist/example_writer.dart';
import 'package:flutter_test/flutter_test.dart';

/// A Messages API reply whose one text block is [json].
String reply(Object json, {String stop = 'end_turn'}) => jsonEncode({
      'id': 'msg_1',
      'type': 'message',
      'role': 'assistant',
      'stop_reason': stop,
      'content': [
        {'type': 'text', 'text': jsonEncode(json)},
      ],
    });

void main() {
  test('the request: the model, a JSON schema, and only the idiom and the title', () {
    final r = suggestRequest(phrase: 'touch base', topic: 'Interview week 1', existing: ['Let’s touch base on Friday.']);
    expect(r['model'], claudeModel);
    expect(r['max_tokens'], greaterThanOrEqualTo(1000));
    final format = (r['output_config'] as Map)['format'] as Map;
    expect(format['type'], 'json_schema');
    expect(((format['schema'] as Map)['required'] as List), containsAll(['meaning', 'examples']));
    final ask = ((r['messages'] as List).single as Map)['content'] as String;
    expect(ask, contains('Phrase: touch base'));
    expect(ask, contains('Lesson: Interview week 1'));
    expect(ask, contains('- Let’s touch base on Friday.'));
    expect(ask, contains('Also give the meaning.'));
    // Given a meaning, Claude keeps it.
    final kept = suggestRequest(phrase: 'touch base', meaning: 'check in briefly');
    expect(((kept['messages'] as List).single as Map)['content'], contains('unchanged'));
  });

  test('sends the key and the API version, and reads the examples back', () async {
    late Map<String, String> sent;
    late Map<String, dynamic> body;
    final s = await suggestExamples(
      apiKey: ' sk-ant-test ',
      phrase: 'touch base',
      post: (url, headers, b) async {
        expect(url.toString(), 'https://api.anthropic.com/v1/messages');
        sent = headers;
        body = jsonDecode(b) as Map<String, dynamic>;
        return (200, reply({'meaning': 'check in briefly', 'examples': [' I wanted to touch base about the offer. ', '', 'Can we touch base next week?']}));
      },
    );
    expect(sent['x-api-key'], 'sk-ant-test');
    expect(sent['anthropic-version'], isNotEmpty);
    expect(body['model'], claudeModel);
    expect(s.meaning, 'check in briefly');
    expect(s.examples, ['I wanted to touch base about the offer.', 'Can we touch base next week?']);
  });

  Future<SuggestException> failure(PostJson post, {String key = 'sk-ant-test'}) async {
    try {
      await suggestExamples(apiKey: key, phrase: 'touch base', post: post);
    } on SuggestException catch (e) {
      return e;
    }
    fail('expected a SuggestException');
  }

  test('says what to do when it fails', () async {
    final noKey = await failure((u, h, b) async => fail('nothing is sent without a key'), key: '  ');
    expect(noKey.needsKey, isTrue);

    final refused = await failure((u, h, b) async => (401, '{"type":"error","error":{"type":"authentication_error","message":"invalid x-api-key"}}'));
    expect(refused.needsKey, isTrue);
    expect(refused.message, contains('Settings'));

    expect((await failure((u, h, b) async => (529, '{}'))).message, contains('busy'));
    expect((await failure((u, h, b) async => (400, '{"type":"error","error":{"message":"bad"}}'))).message, contains('(400): bad'));
    expect((await failure((u, h, b) async => throw const SocketException('down'))).message, contains("can't be reached"));
    expect((await failure((u, h, b) async => (200, reply({}, stop: 'refusal')))).message, contains('declined'));
    expect((await failure((u, h, b) async => (200, reply({}, stop: 'max_tokens')))).message, contains('room'));
    expect((await failure((u, h, b) async => (200, reply({'meaning': 'x', 'examples': []})))).message, contains('could not read'));
    expect((await failure((u, h, b) async => (200, reply(['not', 'an', 'object'])))).message, contains('could not read'));
    expect((await failure((u, h, b) async => (200, 'not json'))).message, contains('could not read'));
  });

  test('a saved key is shown masked', () {
    expect(maskKey('sk-ant-api03-abcdefghijklmnop-WXYZ'), 'sk-ant-…WXYZ');
    expect(maskKey('short'), '••••');
  });
}
