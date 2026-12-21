import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:echo/assist/example_writer.dart';
import 'package:echo/data/app_paths.dart';
import 'package:echo/data/db/database.dart';
import 'package:echo/data/lessons/idiom_set.dart';
import 'package:echo/features/studio/studio_data.dart';
import 'package:echo/link/link_api.dart';
import 'package:echo/link/link_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../support/golden_support.dart';
import '../support/studio_support.dart';

/// A PC (database, folder, link API on a free port) for the phone to talk to.
class _Pc {
  _Pc._(this.data, this.server, this.pairing, this.analyzed, this.imported, this.scripts);
  final TestData data;
  final HttpServer server;
  final LinkPairing pairing;
  final List<(String, String)> analyzed;
  final List<(String, String, String)> imported;
  final List<IdiomSet> scripts;

  /// The lesson each set edits (null: a new lesson), in step with [scripts].
  static final editing = <String?>[];

  /// What /suggest was asked; the phrase 'no key' fails as a missing key.
  static final suggested = <String>[];

  FoundPc get found => FoundPc('Desk', '127.0.0.1', server.port);

  static Future<_Pc> start() async {
    final data = TestData();
    await seedStudioLesson(data);
    final pairing = LinkPairing();
    final analyzed = <(String, String)>[];
    final imported = <(String, String, String)>[];
    final scripts = <IdiomSet>[];
    final api = LinkApi(
      db: data.db,
      paths: data.paths,
      pcName: 'Desk',
      pairing: pairing,
      analyze: (path, text) async {
        analyzed.add((File(path).readAsStringSync(), text));
        return {'duration': 1.0, 'text': text, 'heard': [], 'expected': []};
      },
      startImport: (path, title, type) async {
        imported.add((File(path).readAsStringSync(), title, type));
        return 'L-new';
      },
      startScript: (set, {lessonId}) async {
        scripts.add(set);
        editing.add(lessonId);
        return lessonId ?? 'L-idioms';
      },
      suggest: ({required phrase, meaning = '', topic = '', existing = const []}) async {
        suggested.add('$phrase|$meaning|$topic|${existing.join('/')}');
        if (phrase == 'no key') throw const SuggestException('no key', needsKey: true);
        return const Suggestion(meaning: 'check in briefly', examples: ['Can we touch base Monday?']);
      },
    );
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(api.handle);
    addTearDown(() => server.close(force: true));
    return _Pc._(data, server, pairing, analyzed, imported, scripts);
  }
}

/// A phone: its own empty database and folder.
({EchoDatabase db, AppPaths paths}) _phone() {
  final root = Directory.systemTemp.createTempSync('echo_phone_');
  final db = EchoDatabase(NativeDatabase.memory());
  addTearDown(() async {
    await db.close();
    root.deleteSync(recursive: true);
  });
  return (db: db, paths: AppPaths(root));
}

void main() {
  test('pairing: the code on the PC gives a token; a wrong code gives nothing', () async {
    final pc = await _Pc.start();
    expect((await helloPc('127.0.0.1', port: pc.server.port)).name, 'Desk');
    await expectLater(pairPc(pc.found, '000000' == pc.pairing.code ? '111111' : '000000', 'Pixel'),
        throwsA(isA<LinkException>().having((e) => e.code, 'code', 'wrong_code')));
    final code = pc.pairing.code;
    final linked = await pairPc(pc.found, code, 'Pixel');
    expect(linked.name, 'Desk');
    expect(pc.pairing.phones.single.name, 'Pixel');
    expect(pc.pairing.code, isNot(code), reason: 'a used code is replaced');

    final stranger = LinkClient(LinkedPc(name: 'Desk', host: '127.0.0.1', port: pc.server.port, token: 'guess'));
    await expectLater(stranger.lessons(), throwsA(isA<LinkException>().having((e) => e.code, 'code', 'not_paired')));
    stranger.close();
  });

  test('the address to show: the Wi-Fi one, not the VPN, virtual switch or self-assigned ones', () {
    // This PC's adapters on 2026-12-21, with Astrill connected.
    const interfaces = [
      ('vEthernet (Default Switch)', '172.29.160.1'),
      ('Ethernet', '169.254.160.125'),
      ('Wi-Fi', '192.168.1.45'),
      ('Astrill VPN', '198.18.64.5'),
      ('Bluetooth Network Connection', '169.254.4.109'),
    ];
    expect(lanAddress(interfaces), '192.168.1.45');
    expect(lanAddress(const [('Ethernet 2', '10.0.0.7'), ('Wi-Fi', '172.20.1.3')]), '10.0.0.7');
    expect(lanAddress(const [('Astrill VPN', '198.18.64.5'), ('Ethernet', '169.254.1.1')]), isNull);
  });

  test('five wrong codes in a row replace the code', () {
    final pairing = LinkPairing();
    final code = pairing.code;
    for (var i = 0; i < 5; i++) {
      expect(pairing.pair(code == '123456' ? '654321' : '123456', 'x'), isNull);
    }
    expect(pairing.code, isNot(code));
  });

  test('a lesson copies to the phone and opens in the Studio there', () async {
    final pc = await _Pc.start();
    final client = LinkClient(await pairPc(pc.found, pc.pairing.code, 'Pixel'));
    addTearDown(client.close);

    final lessons = await client.lessons();
    expect(lessons.single.title, 'Morning stand-up');
    expect(lessons.single.ready, isTrue);

    final phone = _phone();
    final progress = <double>[];
    expect(await client.download('L1', phone.db, phone.paths, onProgress: progress.add), 'Morning stand-up');
    expect(progress.last, 1.0);

    final there = await loadStudioLesson(phone.db, phone.paths, 'L1');
    final here = await loadStudioLesson(pc.data.db, pc.data.paths, 'L1');
    expect(there.sentences.length, here.sentences.length);
    expect([for (final s in there.sentences) s.words.map((w) => w.text).join(' ')],
        [for (final s in here.sentences) s.words.map((w) => w.text).join(' ')]);
    expect(File(there.audioPath).lengthSync(), File(here.audioPath).lengthSync());
    expect(p.isWithin(phone.paths.root.path, there.audioPath), isTrue);
  });

  test('downloading again keeps what the phone owns', () async {
    final pc = await _Pc.start();
    final client = LinkClient(await pairPc(pc.found, pc.pairing.code, 'Pixel'));
    addTearDown(client.close);
    final phone = _phone();
    await client.download('L1', phone.db, phone.paths);
    await (phone.db.update(phone.db.lessons)..where((l) => l.id.equals('L1')))
        .write(const LessonsCompanion(favorite: Value(true), lastPositionJson: Value('{"sentence":1}')));
    await (pc.data.db.update(pc.data.db.lessons)..where((l) => l.id.equals('L1'))).write(const LessonsCompanion(title: Value('Stand-up')));

    await client.download('L1', phone.db, phone.paths);
    final l = await (phone.db.select(phone.db.lessons)..where((l) => l.id.equals('L1'))).getSingle();
    expect(l.title, 'Stand-up', reason: 'the PC edit arrives');
    expect(l.favorite, isTrue);
    expect(l.lastPositionJson, '{"sentence":1}');
  });

  test('a take goes to the PC for the word check; a file goes there to import', () async {
    final pc = await _Pc.start();
    final client = LinkClient(await pairPc(pc.found, pc.pairing.code, 'Pixel'));
    addTearDown(client.close);
    final take = File(p.join(Directory.systemTemp.createTempSync('echo_take_').path, 'take.wav'))..writeAsStringSync('RIFF-take');

    final result = await client.analyze(take.path, 'Good morning, everyone.');
    expect(result['text'], 'Good morning, everyone.');
    expect(pc.analyzed.single, ('RIFF-take', 'Good morning, everyone.'));
    expect(Directory(p.join(pc.data.paths.root.path, 'link', 'takes')).listSync(), isEmpty, reason: 'the take is not kept on the PC');

    final bytes = 'MP4-bytes'.codeUnits;
    final id = await client.upload(Stream.value(bytes), bytes.length, r'..\Interview.mp4');
    expect(id, 'L-new');
    expect(pc.imported.single, ('MP4-bytes', 'Interview', 'video'));
  });

  test('an idiom set goes to the PC to be voiced; a set with a problem is refused with it', () async {
    final pc = await _Pc.start();
    final client = LinkClient(await pairPc(pc.found, pc.pairing.code, 'Pixel'));
    addTearDown(client.close);
    const set = IdiomSet(title: 'Teamwork', voice: 'am_puck', idioms: [
      Idiom(phrase: 'touch base', meaning: 'make brief contact', examples: ['Let’s touch base next week.']),
    ]);
    expect(await client.sendScript(set.toJson()), 'L-idioms');
    expect(pc.scripts.single.toJson(), set.toJson());

    await expectLater(
      client.sendScript(const IdiomSet(title: 'Empty', idioms: [Idiom(phrase: '', meaning: 'x')]).toJson()),
      throwsA(isA<LinkException>().having((e) => e.message, 'message', 'Idiom 1 has no phrase.')),
    );
    expect(pc.scripts, hasLength(1));
  });

  test('the phone edits an idiom lesson, and asks the PC for examples', () async {
    _Pc.editing.clear();
    _Pc.suggested.clear();
    final pc = await _Pc.start();
    final client = LinkClient(await pairPc(pc.found, pc.pairing.code, 'Pixel'));
    addTearDown(client.close);
    const set = IdiomSet(title: 'Teamwork', idioms: [Idiom(phrase: 'touch base', examples: ['Let’s touch base.'])]);
    expect(await client.sendScript(set.toJson(), lessonId: 'L9'), 'L9');
    expect(_Pc.editing, ['L9']);

    final s = await client.suggest({'phrase': 'touch base', 'meaning': '', 'topic': 'Teamwork', 'existing': ['Let’s touch base.']});
    expect(Suggestion.fromJson(s).examples, ['Can we touch base Monday?']);
    expect(_Pc.suggested, ['touch base||Teamwork|Let’s touch base.']);
    await expectLater(
      client.suggest({'phrase': 'no key'}),
      throwsA(isA<LinkException>().having((e) => e.message, 'message', contains('on your PC: Settings › Writing help'))),
    );
  });

  test('without the PC the phone gets a clear offline error', () async {
    final pc = await _Pc.start();
    final linked = await pairPc(pc.found, pc.pairing.code, 'Pixel');
    await pc.server.close(force: true);
    final client = LinkClient(linked);
    addTearDown(client.close);
    await expectLater(client.lessons(), throwsA(isA<LinkException>().having((e) => e.offline, 'offline', isTrue)));
  });

  test('discovery: a phone finds the PC by broadcast', () async {
    final socket = await listenForDiscovery('Desk', port: 0, httpPort: 4242);
    addTearDown(socket.close);
    final found = await discoverPcs(port: socket.port, wait: const Duration(milliseconds: 600));
    expect(found.map((f) => (f.name, f.port)), contains(('Desk', 4242)));
  }, skip: Platform.environment['CI'] != null ? 'broadcast is not available on CI' : null);
}
