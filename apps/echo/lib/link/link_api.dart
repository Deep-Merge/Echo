// The PC side of the phone link: a small HTTP API on the local network.
//
//   GET  /hello                    who this is (no pairing needed)
//   POST /pair      {code, name}   the code shown on the PC -> a token
//   GET  /lessons                  the PC's lessons and their import state
//   GET  /lessons/<id>             a lesson pack (rows; see link_pack.dart)
//   GET  /lessons/<id>/audio|pitch its two files
//   POST /analyze?text=...         a take (WAV body) -> the word check
//   POST /imports?name=...         a file to make into a lesson -> its id
//   POST /scripts   {idiom set}    idioms for the PC to voice -> the lesson id
//                                  (?lesson=<id>: edits that lesson, voiced again)
//   POST /suggest   {phrase, ...}  example sentences, written by Claude with
//                                  the PC's key
//
// Everything but /hello and /pair needs `Authorization: Bearer <token>`.
// Only a hash of each token is kept on the PC.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../data/app_paths.dart';
import '../data/db/database.dart';
import '../assist/example_writer.dart';
import '../data/lessons/idiom_set.dart';
import 'link_pack.dart';

const linkProtocol = 1;
const linkPort = 47821;
const discoveryPort = 47822;
const discoverMessage = 'ECHO-DISCOVER 1';

const _maxTakeBytes = 64 << 20;
const _maxImportBytes = 4 << 30;
const _maxScriptBytes = 256 << 10;

/// A phone allowed to use this PC.
class PairedPhone {
  const PairedPhone({required this.name, required this.tokenHash, required this.pairedAt, this.lastSeen});
  final String name;
  final String tokenHash;
  final DateTime pairedAt;
  final DateTime? lastSeen;

  PairedPhone seen(DateTime at) => PairedPhone(name: name, tokenHash: tokenHash, pairedAt: pairedAt, lastSeen: at);

  Map<String, dynamic> toJson() => {
        'name': name,
        'tokenHash': tokenHash,
        'pairedAt': pairedAt.toIso8601String(),
        if (lastSeen != null) 'lastSeen': lastSeen!.toIso8601String(),
      };

  factory PairedPhone.fromJson(Map<String, dynamic> j) => PairedPhone(
        name: j['name'] as String,
        tokenHash: j['tokenHash'] as String,
        pairedAt: DateTime.parse(j['pairedAt'] as String),
        lastSeen: j['lastSeen'] == null ? null : DateTime.parse(j['lastSeen'] as String),
      );
}

String hashToken(String token) => sha256.convert(utf8.encode(token)).toString();

/// The pairing code and the phones it let in. A wrong code five times in a
/// row gets a new code, so it can't be guessed.
class LinkPairing {
  LinkPairing({List<PairedPhone> phones = const [], Random? random, this.onChanged})
      : _random = random ?? Random.secure(),
        phones = [...phones] {
    newCode();
  }

  final Random _random;
  final void Function()? onChanged;
  final List<PairedPhone> phones;
  late String code;
  int _failures = 0;

  void newCode() {
    code = List.generate(6, (_) => _random.nextInt(10)).join();
    _failures = 0;
  }

  /// A token for [name] when [attempt] is the code, else null.
  String? pair(String attempt, String name) {
    if (attempt.replaceAll(RegExp(r'\s'), '') != code) {
      if (++_failures >= 5) newCode();
      onChanged?.call();
      return null;
    }
    final token = base64Url.encode(List.generate(32, (_) => _random.nextInt(256))).replaceAll('=', '');
    phones.add(PairedPhone(name: name, tokenHash: hashToken(token), pairedAt: DateTime.now()));
    newCode();
    onChanged?.call();
    return token;
  }

  PairedPhone? verify(String token) {
    final h = hashToken(token);
    final i = phones.indexWhere((x) => x.tokenHash == h);
    if (i < 0) return null;
    final seen = phones[i].seen(DateTime.now());
    phones[i] = seen;
    return seen;
  }

  void forget(PairedPhone phone) {
    phones.removeWhere((x) => x.tokenHash == phone.tokenHash);
    onChanged?.call();
  }
}

/// Checks the words of a take on this PC (the worker's take.analyze).
typedef LinkAnalyze = Future<Map<String, dynamic>> Function(String path, String text);

/// Starts an import of [path] on this PC; returns the new lesson's id.
typedef LinkImport = Future<String> Function(String path, String title, String sourceType);

/// Starts voicing an idiom set on this PC; returns the lesson's id. With
/// [lessonId], that lesson is edited and voiced again.
typedef LinkScript = Future<String> Function(IdiomSet set, {String? lessonId});

/// Example sentences for a phrase (example_writer.dart).
typedef LinkSuggest = Future<Suggestion> Function({required String phrase, String meaning, String topic, List<String> existing});

class LinkApi {
  LinkApi({
    required this.db,
    required this.paths,
    required this.pcName,
    required this.pairing,
    required this.analyze,
    required this.startImport,
    this.startScript,
    this.suggest,
    this.onActivity,
  });

  final EchoDatabase db;
  final AppPaths paths;
  final String pcName;
  final LinkPairing pairing;
  final LinkAnalyze analyze;
  final LinkImport startImport;
  final LinkScript? startScript;
  final LinkSuggest? suggest;

  /// What a phone just did, for the PC's page: (phone, what).
  final void Function(String phone, String what)? onActivity;

  Future<void> handle(HttpRequest req) async {
    final res = req.response;
    try {
      final parts = req.uri.pathSegments;
      if (req.method == 'GET' && parts.length == 1 && parts[0] == 'hello') {
        return _json(res, {'app': 'echo', 'protocol': linkProtocol, 'name': pcName});
      }
      if (req.method == 'POST' && parts.length == 1 && parts[0] == 'pair') {
        final body = jsonDecode(await utf8.decodeStream(req)) as Map<String, dynamic>;
        final name = (body['name'] as String? ?? 'Phone').trim();
        final token = pairing.pair(body['code'] as String? ?? '', name.isEmpty ? 'Phone' : name);
        if (token == null) return _error(res, 403, 'wrong_code', "That code doesn't match. Check the code on your PC's Phone & PC page.");
        onActivity?.call(name, 'paired');
        return _json(res, {'token': token, 'name': pcName});
      }

      final auth = req.headers.value(HttpHeaders.authorizationHeader) ?? '';
      final phone = auth.startsWith('Bearer ') ? pairing.verify(auth.substring(7)) : null;
      if (phone == null) return _error(res, 401, 'not_paired', 'This phone is no longer paired with the PC. Pair it again.');

      switch ((req.method, parts)) {
        case ('GET', ['lessons']):
          return _json(res, {'lessons': await _lessons()});
        case ('GET', ['lessons', final id]):
          final pack = await packLesson(db, paths, id);
          if (pack == null) return _error(res, 404, 'not_ready', "This lesson isn't ready on the PC.");
          onActivity?.call(phone.name, 'downloaded “${pack.$1.title}”');
          return _json(res, pack.$1.json);
        case ('GET', ['lessons', final id, final kind]):
          final file = PackFile.values.where((f) => f.name == kind).firstOrNull;
          final pack = file == null ? null : await packLesson(db, paths, id);
          if (pack == null) return _error(res, 404, 'not_found', 'No such file.');
          final f = pack.$2[file]!;
          res.headers.contentType = ContentType.binary;
          res.contentLength = await f.length();
          await res.addStream(f.openRead());
          return res.close();
        case ('POST', ['analyze']):
          final text = req.uri.queryParameters['text'] ?? '';
          final dir = Directory(p.join(paths.root.path, 'link', 'takes'))..createSync(recursive: true);
          final take = File(p.join(dir.path, '${const Uuid().v4()}.wav'));
          try {
            if (!await _receive(req, take, _maxTakeBytes)) return _error(res, 413, 'too_large', 'That take is too long.');
            final result = await analyze(take.path, text);
            onActivity?.call(phone.name, 'checked a take');
            return _json(res, result);
          } finally {
            if (take.existsSync()) take.deleteSync();
          }
        case ('POST', ['imports']):
          final name = _safeName(req.uri.queryParameters['name'] ?? 'Recording.wav');
          final dir = Directory(p.join(paths.root.path, 'link', 'uploads', const Uuid().v4()))..createSync(recursive: true);
          final file = File(p.join(dir.path, name));
          if (!await _receive(req, file, _maxImportBytes)) {
            dir.deleteSync(recursive: true);
            return _error(res, 413, 'too_large', 'That file is too large.');
          }
          final ext = p.extension(name).replaceFirst('.', '').toLowerCase();
          const video = {'mp4', 'm4v', 'mov', 'mkv', 'webm', 'avi'};
          final id = await startImport(file.path, p.basenameWithoutExtension(name), video.contains(ext) ? 'video' : 'audio');
          onActivity?.call(phone.name, 'sent “$name” to import');
          return _json(res, {'lessonId': id});
        case ('POST', ['scripts']) when startScript != null:
          if ((req.contentLength) > _maxScriptBytes) return _error(res, 413, 'too_large', 'That idiom set is too long.');
          final body = await utf8.decodeStream(req);
          if (body.length > _maxScriptBytes) return _error(res, 413, 'too_large', 'That idiom set is too long.');
          final set = IdiomSet.fromJson((jsonDecode(body) as Map).cast<String, dynamic>());
          final problem = set.problem;
          if (problem != null) return _error(res, 400, 'bad_script', problem);
          final editing = req.uri.queryParameters['lesson'];
          final id = await startScript!(set, lessonId: editing);
          onActivity?.call(phone.name, editing == null ? 'sent ${set.tidy().idioms.length} idioms to voice' : 'edited “${set.tidy().title}”');
          return _json(res, {'lessonId': id});
        case ('POST', ['suggest']) when suggest != null:
          final body = await utf8.decodeStream(req);
          if (body.length > _maxScriptBytes) return _error(res, 413, 'too_large', 'That is too long.');
          final j = (jsonDecode(body) as Map).cast<String, dynamic>();
          try {
            final s = await suggest!(
              phrase: j['phrase'] as String? ?? '',
              meaning: j['meaning'] as String? ?? '',
              topic: j['topic'] as String? ?? '',
              existing: [...(j['existing'] as List? ?? const []).cast<String>()],
            );
            return _json(res, s.toJson());
          } on SuggestException catch (e) {
            return _error(res, 400, 'suggest_failed',
                e.needsKey ? 'Add your Anthropic API key in Echo on your PC: Settings › Writing help.' : e.message);
          }
      }
      return _error(res, 404, 'not_found', 'Unknown request.');
    } on Object catch (e) {
      try {
        return _error(res, 500, 'failed', '$e');
      } on Object {
        // The response had already started; the phone sees a broken transfer.
      }
    }
  }

  Future<List<Map<String, dynamic>>> _lessons() async {
    final lessons = await (db.select(db.lessons)..where((l) => l.status.isNotValue('archived'))).get();
    final jobs = await (db.select(db.jobs)..where((j) => j.operation.equals('import'))).get();
    final jobOf = {for (final j in jobs) if (j.lessonId != null) j.lessonId!: j};
    lessons.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return [
      for (final l in lessons)
        {
          'id': l.id,
          'title': l.title,
          'status': l.status,
          'revision': l.activeRevisionId,
          'stage': jobOf[l.id]?.stage,
          'progress': jobOf[l.id]?.progress,
          'error': jobOf[l.id]?.error,
          'createdAt': l.createdAt.toIso8601String(),
        },
    ];
  }

  /// Writes the body to [to]; false when it is larger than [max].
  Future<bool> _receive(HttpRequest req, File to, int max) async {
    if (req.contentLength > max) return false;
    final sink = to.openWrite();
    var n = 0;
    try {
      await for (final chunk in req) {
        n += chunk.length;
        if (n > max) return false;
        sink.add(chunk);
      }
    } finally {
      await sink.close();
    }
    return true;
  }

  static String _safeName(String name) {
    final base = p.basename(name.replaceAll(r'\', '/')).replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1f]'), '_').trim();
    return base.isEmpty || base.startsWith('.') ? 'Recording$base' : base;
  }

  Future<void> _json(HttpResponse res, Object body, [int status = 200]) {
    res.statusCode = status;
    res.headers.contentType = ContentType.json;
    res.write(jsonEncode(body));
    return res.close();
  }

  Future<void> _error(HttpResponse res, int status, String code, String message) =>
      _json(res, {'error': code, 'message': message}, status);
}

/// The address a phone on the same Wi-Fi can reach this PC at: a private
/// LAN address (192.168.x, then 10.x, then 172.16–31.x) on a real network
/// card. VPNs (Astrill's 198.18.x and the like), virtual switches (Hyper-V,
/// WSL, Docker, VirtualBox), Bluetooth and self-assigned 169.254.x addresses
/// are skipped. Null when there is none.
String? lanAddress(List<(String, String)> interfaces) {
  final skip = RegExp(r'vEthernet|Hyper-V|VirtualBox|VMware|WSL|Docker|Bluetooth|Loopback|Astrill|VPN|TAP|TUN|WireGuard|Tailscale|ZeroTier|Npcap',
      caseSensitive: false);
  int? rank(String ip) {
    final o = ip.split('.').map(int.tryParse).toList();
    if (o.length != 4 || o.contains(null)) return null;
    final (a, b) = (o[0]!, o[1]!);
    if (a == 192 && b == 168) return 0;
    if (a == 10) return 1;
    if (a == 172 && b >= 16 && b <= 31) return 2;
    return null; // 169.254 (no DHCP), 198.18 (VPNs), 100.64 (carrier/VPN), public
  }

  final candidates = [
    for (final (name, ip) in interfaces)
      if (!skip.hasMatch(name) && rank(ip) != null) (rank(ip)!, name, ip),
  ]..sort((x, y) => x.$1.compareTo(y.$1));
  return candidates.isEmpty ? null : candidates.first.$3;
}

/// Answers phones looking for Echo on the local network.
Future<RawDatagramSocket> listenForDiscovery(String pcName, {int port = discoveryPort, int httpPort = linkPort}) async {
  final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, port, reuseAddress: true);
  socket.listen((event) {
    if (event != RawSocketEvent.read) return;
    final d = socket.receive();
    if (d == null || utf8.decode(d.data, allowMalformed: true).trim() != discoverMessage) return;
    socket.send(utf8.encode(jsonEncode({'app': 'echo', 'protocol': linkProtocol, 'name': pcName, 'port': httpPort})), d.address, d.port);
  });
  return socket;
}
