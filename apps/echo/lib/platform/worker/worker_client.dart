import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// An error the worker reported, or that happened talking to it.
class WorkerException implements Exception {
  const WorkerException(this.code, this.message, [this.hint]);

  factory WorkerException.fromJson(Map<String, dynamic> j) => WorkerException(j['code'] as String? ?? 'internal', j['message'] as String? ?? 'Unknown error.', j['hint'] as String?);

  /// Worker codes (protocol.py ErrorCode) plus client-side ones:
  /// worker_unavailable, worker_crashed.
  final String code;
  final String message;
  final String? hint;

  bool get cancelled => code == 'cancelled';

  Map<String, dynamic> toJson() => {'code': code, 'message': message, if (hint != null) 'hint': hint};

  @override
  String toString() => 'WorkerException($code): $message${hint == null ? '' : ' ($hint)'}';
}

@immutable
class WorkerProgress {
  const WorkerProgress(this.stage, this.fraction, this.message, this.extra);
  final String stage;
  final double? fraction;
  final String? message;
  final Map<String, dynamic> extra;
}

/// One line-oriented pipe to a worker process.
abstract interface class WorkerTransport {
  Stream<String> get lines;
  void send(String line);
  Future<int> get exitCode;
  void kill();
}

/// How to start the worker.
@immutable
class WorkerCommand {
  const WorkerCommand(this.executable, this.arguments, {this.workingDirectory, this.environment});
  final String executable;
  final List<String> arguments;
  final String? workingDirectory;
  final Map<String, String>? environment;

  @override
  String toString() => '$executable ${arguments.join(' ')}';
}

class ProcessTransport implements WorkerTransport {
  ProcessTransport._(this._process, this.lines);

  static Future<ProcessTransport> start(WorkerCommand command, {void Function(String line)? onStderr}) async {
    final process = await Process.start(
      command.executable,
      command.arguments,
      workingDirectory: command.workingDirectory,
      environment: {'PYTHONUNBUFFERED': '1', 'PYTHONIOENCODING': 'utf-8', ...?command.environment},
    );
    process.stderr.transform(utf8.decoder).transform(const LineSplitter()).listen(onStderr ?? (l) => debugPrint('[worker] $l'));
    final lines = process.stdout.transform(utf8.decoder).transform(const LineSplitter()).asBroadcastStream();
    return ProcessTransport._(process, lines);
  }

  final Process _process;
  @override
  final Stream<String> lines;

  @override
  void send(String line) => _process.stdin.add(utf8.encode('$line\n'));
  @override
  Future<int> get exitCode => _process.exitCode;
  @override
  void kill() => _process.kill();
}

/// A request in flight.
class WorkerCall {
  WorkerCall._(this.id, this._client);
  final String id;
  final WorkerClient _client;
  final _progress = StreamController<WorkerProgress>.broadcast();
  final _result = Completer<Map<String, dynamic>>();

  Stream<WorkerProgress> get progress => _progress.stream;
  Future<Map<String, dynamic>> get result => _result.future;

  /// Asks the worker to stop; [result] then fails with code `cancelled`.
  void cancel() => _client._cancel(id);

  void _finish({Map<String, dynamic>? result, WorkerException? error}) {
    if (_result.isCompleted) return;
    if (error != null) {
      _result.completeError(error);
    } else {
      _result.complete(result ?? const {});
    }
    _progress.close();
  }
}

/// Talks to the Python worker (workers/echo_worker) over JSON lines.
///
/// Starts the process on first use, restarts it on the next call after a
/// crash (failing whatever was in flight with `worker_crashed`), and shuts
/// it down after [idleTimeout] without requests to give memory back.
class WorkerClient {
  WorkerClient(this._spawn, {this.idleTimeout = const Duration(minutes: 5), this.readyTimeout = const Duration(seconds: 60)});

  final Future<WorkerTransport> Function() _spawn;
  final Duration idleTimeout;
  final Duration readyTimeout;

  WorkerTransport? _transport;
  Future<WorkerTransport>? _starting;
  StreamSubscription<String>? _sub;
  final _calls = <String, WorkerCall>{};
  int _nextId = 0;
  Timer? _idle;
  int _crashes = 0;
  bool _disposed = false;

  /// Lines the worker logged ({"event": "log"}): level and message.
  final _logs = StreamController<(String, String)>.broadcast();
  Stream<(String, String)> get logs => _logs.stream;

  bool get isRunning => _transport != null;
  int get inFlight => _calls.length;

  /// Starts [method]; progress arrives on the returned call's stream.
  WorkerCall start(String method, [Map<String, dynamic> params = const {}]) {
    if (_disposed) throw StateError('WorkerClient disposed');
    final call = WorkerCall._('c${_nextId++}', this);
    _calls[call.id] = call;
    _idle?.cancel();
    _ensureRunning().then(
      (t) {
        if (_calls.containsKey(call.id)) {
          t.send(jsonEncode({'id': call.id, 'method': method, 'params': params}));
        }
      },
      onError: (Object e) {
        _calls.remove(call.id);
        call._finish(error: e is WorkerException ? e : WorkerException('worker_unavailable', '$e'));
        _scheduleIdle();
      },
    );
    return call;
  }

  /// Convenience: start and wait for the result.
  Future<Map<String, dynamic>> call(String method, [Map<String, dynamic> params = const {}, void Function(WorkerProgress)? onProgress]) {
    final c = start(method, params);
    if (onProgress != null) c.progress.listen(onProgress);
    return c.result;
  }

  Future<WorkerTransport> _ensureRunning() {
    final t = _transport;
    if (t != null) return Future.value(t);
    return _starting ??= _launch().whenComplete(() => _starting = null);
  }

  Future<WorkerTransport> _launch() async {
    if (_crashes >= 3) {
      // Back off after repeated crashes so a broken install doesn't spin.
      await Future<void>.delayed(Duration(seconds: (2 * (_crashes - 2)).clamp(0, 30)));
    }
    final WorkerTransport t;
    try {
      t = await _spawn();
    } catch (e) {
      throw WorkerException('worker_unavailable', 'Echo couldn\'t start its speech worker: $e', 'Reinstall Echo, or check that the worker files are present.');
    }
    final ready = Completer<void>();
    _sub = t.lines.listen((line) => _onLine(line, ready), onDone: () => _onExit(t, ready));
    unawaited(t.exitCode.then((_) => _onExit(t, ready)));
    try {
      await ready.future.timeout(readyTimeout);
    } on TimeoutException {
      t.kill();
      throw const WorkerException('worker_unavailable', 'The speech worker didn\'t start in time.', 'Try again; if it keeps happening, restart Echo.');
    }
    _transport = t;
    return t;
  }

  void _onLine(String line, Completer<void> ready) {
    final Map<String, dynamic> msg;
    try {
      msg = jsonDecode(line) as Map<String, dynamic>;
    } catch (_) {
      debugPrint('[worker] non-protocol line: $line');
      return;
    }
    final event = msg['event'];
    if (event == 'ready') {
      _crashes = 0;
      if (!ready.isCompleted) ready.complete();
      return;
    }
    if (event == 'log') {
      _logs.add((msg['level'] as String? ?? 'info', msg['message'] as String? ?? ''));
      return;
    }
    final call = _calls[msg['id']];
    if (call == null) return;
    if (event == 'progress') {
      final extra = Map<String, dynamic>.of(msg)..removeWhere((k, _) => const {'id', 'event', 'stage', 'fraction', 'message'}.contains(k));
      call._progress.add(WorkerProgress(msg['stage'] as String? ?? '', (msg['fraction'] as num?)?.toDouble(), msg['message'] as String?, extra));
      return;
    }
    _calls.remove(call.id);
    if (msg['error'] is Map) {
      call._finish(error: WorkerException.fromJson((msg['error'] as Map).cast<String, dynamic>()));
    } else {
      call._finish(result: (msg['result'] as Map?)?.cast<String, dynamic>() ?? const {});
    }
    _scheduleIdle();
  }

  void _onExit(WorkerTransport t, Completer<void> ready) {
    if (!identical(_transport, t) && ready.isCompleted) return;
    final expected = _stopping;
    _transport = null;
    _sub?.cancel();
    _sub = null;
    if (!ready.isCompleted) {
      ready.completeError(const WorkerException('worker_unavailable', 'The speech worker exited while starting.', 'Check the worker log.'));
    }
    if (!expected) _crashes++;
    final pending = _calls.values.toList();
    _calls.clear();
    for (final c in pending) {
      c._finish(
        error: expected ? const WorkerException('cancelled', 'Cancelled.') : const WorkerException('worker_crashed', 'The speech worker stopped unexpectedly.', 'Echo will restart it; try again.'),
      );
    }
    _stopping = false;
  }

  bool _stopping = false;

  void _cancel(String id) {
    final t = _transport;
    if (t != null && _calls.containsKey(id)) {
      t.send(
        jsonEncode({
          'method': 'cancel',
          'params': {'id': id},
        }),
      );
    }
  }

  void _scheduleIdle() {
    _idle?.cancel();
    if (_calls.isEmpty && _transport != null) {
      _idle = Timer(idleTimeout, () => unawaited(stop()));
    }
  }

  /// Stops the worker politely (in-flight calls fail with `cancelled`).
  Future<void> stop() async {
    _idle?.cancel();
    final t = _transport;
    if (t == null) return;
    _stopping = true;
    try {
      t.send(jsonEncode({'method': 'shutdown'}));
    } catch (_) {}
    await t.exitCode.timeout(
      const Duration(seconds: 5),
      onTimeout: () {
        t.kill();
        return -1;
      },
    );
  }

  Future<void> dispose() async {
    _disposed = true;
    await stop();
    await _logs.close();
  }
}
