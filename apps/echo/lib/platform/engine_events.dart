import 'dart:async';

import 'package:echo_native/echo_native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'audio_backend.dart';

/// Engine events (playback finished, speech start/end, device lost, ...) as a
/// broadcast stream. The native queue is drained by one poller while anyone
/// listens; every listener sees every event.
final engineEventsProvider = Provider<Stream<EngineEvent>>((ref) {
  final backend = ref.watch(audioBackendProvider);
  if (backend == null) return const Stream.empty();
  Timer? timer;
  late final StreamController<EngineEvent> controller;
  controller = StreamController<EngineEvent>.broadcast(
    onListen: () {
      timer = Timer.periodic(const Duration(milliseconds: 40), (_) {
        for (final e in backend.pollEvents()) {
          controller.add(e);
        }
      });
    },
    onCancel: () {
      timer?.cancel();
      timer = null;
    },
  );
  ref.onDispose(() {
    timer?.cancel();
    controller.close();
  });
  return controller.stream;
});
