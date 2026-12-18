import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'worker_client.dart';
import 'worker_provider.dart';

/// One downloadable model, as the worker's `models.list` reports it.
@immutable
class ModelInfo {
  const ModelInfo({
    required this.id,
    required this.state,
    required this.bytes,
    required this.size,
    required this.license,
    required this.purpose,
    required this.role,
  });

  factory ModelInfo.fromJson(Map<String, dynamic> j) => ModelInfo(
        id: j['id'] as String,
        state: j['state'] as String,
        bytes: (j['bytes'] as num?)?.toInt() ?? 0,
        size: (j['size'] as num?)?.toInt() ?? 0,
        license: j['license'] as String? ?? '',
        purpose: j['purpose'] as String? ?? '',
        role: j['role'] as String? ?? 'optional',
      );

  final String id;

  /// installed | partial | missing
  final String state;
  final int bytes;
  final int size;
  final String license;
  final String purpose;

  /// required | optional | evaluation
  final String role;

  bool get installed => state == 'installed';
  bool get required => role == 'required';
}

/// Models the app offers, required ones first (evaluation-only ones are hidden). Null when the
/// speech worker isn't available.
final modelsProvider = FutureProvider<List<ModelInfo>?>((ref) async {
  final worker = ref.watch(workerClientProvider);
  if (worker == null) return null;
  final result = await worker.call('models.list');
  final list = [
    for (final m in (result['models'] as List).cast<Map<String, dynamic>>())
      if (m['role'] != 'evaluation') ModelInfo.fromJson(m),
  ];
  // What import needs comes first; the registry order holds otherwise.
  final required = [for (final m in list) if (m.required) m];
  return [...required, ...list.where((m) => !m.required)];
});

/// Downloads in progress: model id -> fraction done.
class ModelDownloads extends Notifier<Map<String, double>> {
  final _calls = <String, WorkerCall>{};

  @override
  Map<String, double> build() {
    ref.onDispose(() {
      for (final c in _calls.values) {
        c.cancel();
      }
    });
    return const {};
  }

  /// Downloads [id] (resuming a partial one). Throws [WorkerException] on
  /// failure; a cancel completes quietly.
  Future<void> download(String id) async {
    final worker = ref.read(workerClientProvider);
    if (worker == null || _calls.containsKey(id)) return;
    final call = worker.start('models.download', {'model': id});
    _calls[id] = call;
    state = {...state, id: 0};
    final sub = call.progress.listen((p) {
      if (_calls.containsKey(id)) state = {...state, id: p.fraction ?? 0};
    });
    try {
      await call.result;
    } on WorkerException catch (e) {
      if (!e.cancelled) rethrow;
    } finally {
      _calls.remove(id);
      unawaited(sub.cancel());
      state = {...state}..remove(id);
      ref.invalidate(modelsProvider);
    }
  }

  void cancel(String id) => _calls[id]?.cancel();

  Future<void> remove(String id) async {
    final worker = ref.read(workerClientProvider);
    if (worker == null) return;
    await worker.call('models.remove', {'model': id});
    ref.invalidate(modelsProvider);
  }
}

final modelDownloadsProvider = NotifierProvider<ModelDownloads, Map<String, double>>(ModelDownloads.new);
