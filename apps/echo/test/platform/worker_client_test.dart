import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:echo/platform/worker/worker_client.dart';
import 'package:echo/platform/worker/worker_locator.dart';
import 'package:flutter_test/flutter_test.dart';

/// An in-memory worker: answers like echo_worker's server.
class FakeTransport implements WorkerTransport {
  FakeTransport({this.sayReady = true}) {
    // Like a real pipe, nothing is lost before the client listens.
    _out = StreamController<String>.broadcast(
      onListen: () {
        if (sayReady) scheduleMicrotask(() => emit({'event': 'ready', 'version': 'test', 'protocol': 1}));
      },
    );
  }

  final bool sayReady;
  late final StreamController<String> _out;
  final _exit = Completer<int>();
  final sent = <Map<String, dynamic>>[];
  final cancelled = <String>{};

  void emit(Map<String, dynamic> msg) => _out.add(jsonEncode(msg));

  @override
  Stream<String> get lines => _out.stream;

  @override
  void send(String line) {
    final msg = jsonDecode(line) as Map<String, dynamic>;
    sent.add(msg);
    final id = msg['id'];
    switch (msg['method']) {
      case 'ping':
        emit({
          'id': id,
          'result': {'pong': true},
        });
      case 'slow':
        emit({'id': id, 'event': 'progress', 'stage': 'work', 'fraction': 0.5, 'extra': 1});
      case 'fail':
        emit({
          'id': id,
          'error': {'code': 'decode_failed', 'message': 'bad file', 'hint': 'try mp3'},
        });
      case 'cancel':
        final target = (msg['params'] as Map)['id'] as String;
        cancelled.add(target);
        emit({
          'id': target,
          'error': {'code': 'cancelled', 'message': 'Cancelled.'},
        });
      case 'shutdown':
        crash(0);
    }
  }

  void crash([int code = 1]) {
    if (!_exit.isCompleted) _exit.complete(code);
    _out.close();
  }

  @override
  Future<int> get exitCode => _exit.future;
  @override
  void kill() => crash(-1);
}

void main() {
  late List<FakeTransport> spawned;
  WorkerClient client({Duration idle = const Duration(minutes: 5), bool ready = true}) {
    spawned = [];
    return WorkerClient(
      () async {
        final t = FakeTransport(sayReady: ready);
        spawned.add(t);
        return t;
      },
      idleTimeout: idle,
      readyTimeout: const Duration(milliseconds: 300),
    );
  }

  test('starts lazily, then answers calls', () async {
    final c = client();
    expect(c.isRunning, isFalse);
    expect(await c.call('ping'), {'pong': true});
    expect(spawned, hasLength(1));
    expect(await c.call('ping'), {'pong': true});
    expect(spawned, hasLength(1), reason: 'one process for many calls');
  });

  test('progress then result, errors carry code and hint', () async {
    final c = client();
    final call = c.start('slow', {'n': 1});
    final progress = <WorkerProgress>[];
    call.progress.listen(progress.add);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(progress.single.stage, 'work');
    expect(progress.single.fraction, 0.5);
    expect(progress.single.extra, {'extra': 1});
    spawned.single.emit({
      'id': call.id,
      'result': {'done': true},
    });
    expect(await call.result, {'done': true});

    await expectLater(c.call('fail'), throwsA(isA<WorkerException>().having((e) => e.code, 'code', 'decode_failed').having((e) => e.hint, 'hint', 'try mp3')));
  });

  test('cancel sends a cancel message and fails the call', () async {
    final c = client();
    final call = c.start('slow');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    call.cancel();
    await expectLater(call.result, throwsA(isA<WorkerException>().having((e) => e.cancelled, 'cancelled', isTrue)));
    expect(spawned.single.cancelled, {call.id});
  });

  test('a crash fails calls in flight and the next call restarts the worker', () async {
    final c = client();
    final call = c.start('slow');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    spawned.single.crash();
    await expectLater(call.result, throwsA(isA<WorkerException>().having((e) => e.code, 'code', 'worker_crashed')));
    expect(c.isRunning, isFalse);
    expect(await c.call('ping'), {'pong': true});
    expect(spawned, hasLength(2));
  });

  test('a worker that never says ready is reported, not waited on forever', () async {
    final c = client(ready: false);
    await expectLater(c.call('ping'), throwsA(isA<WorkerException>().having((e) => e.code, 'code', 'worker_unavailable')));
  });

  test('stops after the idle timeout', () async {
    final c = client(idle: const Duration(milliseconds: 50));
    await c.call('ping');
    expect(c.isRunning, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(c.isRunning, isFalse);
    expect(spawned.single.sent.last['method'], 'shutdown');
  });

  test('locator finds the development venv from inside the repo', () {
    final cmd = locateWorker(environment: const {}, executable: r'C:\nowhere\echo.exe');
    final venv = File('../../workers/echo_worker/.venv/Scripts/python.exe');
    if (!venv.existsSync()) {
      expect(cmd, isNull);
      return;
    }
    expect(cmd, isNotNull);
    expect(cmd!.executable.replaceAll(r'\', '/'), endsWith('workers/echo_worker/.venv/Scripts/python.exe'));
    expect(cmd.arguments, ['-u', '-m', 'echo_worker']);
  });

  test('real worker round trip (skipped without the dev venv)', () async {
    final cmd = locateWorker(environment: const {});
    if (cmd == null) return;
    final c = WorkerClient(() => ProcessTransport.start(cmd));
    addTearDown(c.dispose);
    final r = await c.call('ping', {'echo': 'hi'});
    expect(r['pong'], isTrue);
    expect(r['echo'], 'hi');
    final models = await c.call('models.list');
    expect((models['models'] as List).map((m) => (m as Map)['id']), contains('charsiu-en-fc10ms'));
  }, timeout: const Timeout(Duration(seconds: 60)));
}
