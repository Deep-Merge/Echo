// The phone side of the phone link: finds the PC, pairs with it, copies its
// lessons, sends takes for the word check and files to import.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../data/app_paths.dart';
import '../data/db/database.dart';
import 'link_api.dart';
import 'link_pack.dart';

class LinkException implements Exception {
  const LinkException(this.code, this.message);
  final String code;
  final String message;

  /// The PC can't be reached (off, asleep, another network).
  bool get offline => code == 'offline';

  @override
  String toString() => message;
}

/// A PC that answered on the network.
class FoundPc {
  const FoundPc(this.name, this.host, this.port);
  final String name;
  final String host;
  final int port;
}

/// The PC this phone is paired with.
class LinkedPc {
  const LinkedPc({required this.name, required this.host, required this.port, required this.token});
  final String name;
  final String host;
  final int port;
  final String token;

  LinkedPc at(String host, int port) => LinkedPc(name: name, host: host, port: port, token: token);

  Map<String, dynamic> toJson() => {'name': name, 'host': host, 'port': port, 'token': token};
  factory LinkedPc.fromJson(Map<String, dynamic> j) =>
      LinkedPc(name: j['name'] as String, host: j['host'] as String, port: j['port'] as int, token: j['token'] as String);
}

/// A lesson on the PC.
class RemoteLesson {
  const RemoteLesson({required this.id, required this.title, required this.status, this.revision, this.stage, this.progress, this.error});
  final String id;
  final String title;
  final String status;

  /// The active revision; changes when the lesson is edited on the PC.
  final String? revision;
  final String? stage;
  final double? progress;
  final String? error;

  bool get ready => revision != null && (status == 'ready' || status == 'needs_review');
  bool get failed => !ready && (status == 'failed' || stage == 'failed' || stage == 'cancelled');
  bool get preparing => !ready && !failed;

  factory RemoteLesson.fromJson(Map<String, dynamic> j) => RemoteLesson(
        id: j['id'] as String,
        title: j['title'] as String,
        status: j['status'] as String,
        revision: j['revision'] as String?,
        stage: j['stage'] as String?,
        progress: (j['progress'] as num?)?.toDouble(),
        error: j['error'] as String?,
      );
}

const _quick = Duration(seconds: 4);

Uri _uri(String host, int port, String path, [Map<String, String>? query]) =>
    Uri(scheme: 'http', host: host, port: port, path: path, queryParameters: query);

Future<T> _guard<T>(Future<T> Function() f) async {
  try {
    return await f();
  } on SocketException {
    throw const LinkException('offline', "Can't reach your PC. Check that Echo is open on it and both are on the same Wi-Fi.");
  } on TimeoutException {
    throw const LinkException('offline', "Your PC didn't answer in time. Check that Echo is open on it and both are on the same Wi-Fi.");
  } on HttpException {
    throw const LinkException('offline', 'The connection to your PC broke off. Try again.');
  }
}

Future<Map<String, dynamic>> _readJson(HttpClientResponse r) async {
  final text = await utf8.decodeStream(r);
  final body = text.isEmpty ? <String, dynamic>{} : jsonDecode(text) as Map<String, dynamic>;
  if (r.statusCode >= 400) {
    throw LinkException(body['error'] as String? ?? 'failed', body['message'] as String? ?? 'Your PC refused the request (${r.statusCode}).');
  }
  return body;
}

/// Looks for Echo PCs on this network for [wait].
Future<List<FoundPc>> discoverPcs({Duration wait = const Duration(milliseconds: 1500), int port = discoveryPort}) async {
  final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
  socket.broadcastEnabled = true;
  final found = <String, FoundPc>{};
  socket.listen((event) {
    if (event != RawSocketEvent.read) return;
    final d = socket.receive();
    if (d == null) return;
    try {
      final j = jsonDecode(utf8.decode(d.data)) as Map<String, dynamic>;
      if (j['app'] != 'echo') return;
      found[d.address.address] = FoundPc(j['name'] as String? ?? d.address.address, d.address.address, j['port'] as int? ?? linkPort);
    } on Object {
      // Not ours.
    }
  });
  final targets = {InternetAddress('255.255.255.255')};
  for (final i in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
    for (final a in i.addresses) {
      if (a.isLoopback) continue;
      final b = a.rawAddress;
      targets.add(InternetAddress.fromRawAddress(Uint8List.fromList([b[0], b[1], b[2], 255])));
    }
  }
  final message = utf8.encode(discoverMessage);
  for (var round = 0; round < 3; round++) {
    for (final t in targets) {
      try {
        socket.send(message, t, port);
      } on SocketException {
        // That interface can't broadcast.
      }
    }
    await Future<void>.delayed(wait ~/ 3);
  }
  socket.close();
  return found.values.toList();
}

/// Whether Echo answers at [host]; its name.
Future<FoundPc> helloPc(String host, {int port = linkPort, HttpClient? http}) => _guard(() async {
      final client = http ?? HttpClient();
      final r = await (await client.getUrl(_uri(host, port, '/hello')).timeout(_quick)).close().timeout(_quick);
      final j = await _readJson(r);
      if (j['app'] != 'echo') throw const LinkException('not_echo', "That address isn't Echo.");
      return FoundPc(j['name'] as String, host, port);
    });

/// Pairs with [pc] using the code it shows.
Future<LinkedPc> pairPc(FoundPc pc, String code, String phoneName, {HttpClient? http}) => _guard(() async {
      final client = http ?? HttpClient();
      final req = await client.postUrl(_uri(pc.host, pc.port, '/pair')).timeout(_quick);
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({'code': code, 'name': phoneName}));
      final j = await _readJson(await req.close().timeout(_quick));
      return LinkedPc(name: j['name'] as String? ?? pc.name, host: pc.host, port: pc.port, token: j['token'] as String);
    });

class LinkClient {
  LinkClient(this.pc, {HttpClient? http}) : _http = http ?? (HttpClient()..connectionTimeout = _quick);
  final LinkedPc pc;
  final HttpClient _http;

  Future<HttpClientRequest> _open(String method, String path, [Map<String, String>? query]) async {
    final req = await _http.openUrl(method, _uri(pc.host, pc.port, path, query)).timeout(_quick);
    req.headers.set(HttpHeaders.authorizationHeader, 'Bearer ${pc.token}');
    return req;
  }

  Future<List<RemoteLesson>> lessons() => _guard(() async {
        final j = await _readJson(await (await _open('GET', '/lessons')).close().timeout(_quick));
        return [for (final l in j['lessons'] as List) RemoteLesson.fromJson((l as Map).cast())];
      });

  /// Copies lesson [id] to this phone. [onProgress] gets 0–1.
  Future<String> download(String id, EchoDatabase db, AppPaths paths, {void Function(double)? onProgress}) => _guard(() async {
        final pack = LessonPack(await _readJson(await (await _open('GET', '/lessons/$id')).close().timeout(_quick)));
        final total = PackFile.values.fold<int>(0, (s, f) => s + pack.bytesOf(f));
        var done = 0;
        for (final f in PackFile.values) {
          final target = File(paths.absolute(pack.relativePathOf(f)));
          final part = File('${target.path}.part');
          await part.parent.create(recursive: true);
          final r = await (await _open('GET', '/lessons/$id/${f.name}')).close();
          if (r.statusCode >= 400) await _readJson(r);
          final sink = part.openWrite();
          var got = 0;
          try {
            await for (final chunk in r.timeout(const Duration(seconds: 30))) {
              sink.add(chunk);
              got += chunk.length;
              done += chunk.length;
              if (total > 0) onProgress?.call(done / total);
            }
          } finally {
            await sink.close();
          }
          if (got != pack.bytesOf(f)) {
            await part.delete();
            throw const LinkException('offline', 'The download from your PC stopped part-way. Try again.');
          }
          if (await target.exists()) await target.delete();
          await part.rename(target.path);
        }
        await applyPack(db, pack);
        return pack.title;
      });

  /// The word check of a take, as take.analyze returns it.
  Future<Map<String, dynamic>> analyze(String path, String text) => _guard(() async {
        final req = await _open('POST', '/analyze', {'text': text});
        final file = File(path);
        req.headers.contentType = ContentType('audio', 'wav');
        req.contentLength = await file.length();
        await req.addStream(file.openRead());
        return _readJson(await req.close().timeout(const Duration(seconds: 60)));
      });

  /// Sends a file for the PC to import; the new lesson's id.
  Future<String> upload(Stream<List<int>> data, int length, String name, {void Function(double)? onProgress}) => _guard(() async {
        final req = await _open('POST', '/imports', {'name': name});
        req.contentLength = length;
        var sent = 0;
        await req.addStream(data.map((chunk) {
          sent += chunk.length;
          if (length > 0) onProgress?.call(sent / length);
          return chunk;
        }));
        final j = await _readJson(await req.close().timeout(const Duration(minutes: 2)));
        return j['lessonId'] as String;
      });

  /// Sends an idiom set for the PC to voice; the lesson's id. With
  /// [lessonId], the PC edits that lesson and voices it again.
  Future<String> sendScript(Map<String, dynamic> set, {String? lessonId}) => _guard(() async {
        final req = await _open('POST', '/scripts', {'lesson': ?lessonId});
        final body = utf8.encode(jsonEncode(set));
        req.headers.contentType = ContentType.json;
        req.contentLength = body.length;
        req.add(body);
        final j = await _readJson(await req.close().timeout(const Duration(seconds: 30)));
        return j['lessonId'] as String;
      });

  /// Example sentences for a phrase, written on the PC.
  Future<Map<String, dynamic>> suggest(Map<String, dynamic> request) => _guard(() async {
        final req = await _open('POST', '/suggest');
        final body = utf8.encode(jsonEncode(request));
        req.headers.contentType = ContentType.json;
        req.contentLength = body.length;
        req.add(body);
        return _readJson(await req.close().timeout(const Duration(seconds: 100)));
      });

  void close() => _http.close(force: true);
}
