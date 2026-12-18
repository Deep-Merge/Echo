import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'worker_client.dart';
import 'worker_locator.dart';

/// Where the worker lives; null when it isn't installed. Overridable in tests.
final workerCommandProvider = Provider<WorkerCommand?>((ref) => locateWorker());

/// The shared worker client, or null when there is no worker to run.
final workerClientProvider = Provider<WorkerClient?>((ref) {
  final command = ref.watch(workerCommandProvider);
  if (command == null) return null;
  final client = WorkerClient(() => ProcessTransport.start(command, onStderr: (l) => debugPrint('[worker] $l')));
  ref.onDispose(client.dispose);
  return client;
});
