import 'dart:async';

import 'package:echo_native/echo_native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/components/components.dart';
import '../../platform/audio_devices.dart';
import '../../platform/engine_events.dart';

/// Applies saved audio devices at startup and reacts to devices coming and
/// going: switch to the Windows default, say so, and never restart a
/// recording silently (spec §5.1).
class DeviceWatcher extends ConsumerStatefulWidget {
  const DeviceWatcher({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<DeviceWatcher> createState() => _DeviceWatcherState();
}

class _DeviceWatcherState extends ConsumerState<DeviceWatcher> {
  StreamSubscription<EngineEvent>? _sub;

  @override
  void initState() {
    super.initState();
    // Apply saved devices now, not on the first visit to Settings.
    ref.read(audioDevicesProvider);
    _sub = ref.read(engineEventsProvider).listen(_onEvent);
  }

  void _onEvent(EngineEvent e) {
    if (!mounted) return;
    final devices = ref.read(audioDevicesProvider.notifier);
    switch (e.type) {
      case EngineEventType.deviceLost:
        devices.onDeviceLost(e.kind!);
        final input = e.kind == DeviceKind.input;
        EchoToast.show(
          context,
          input
              ? 'Microphone disconnected. Recording stopped and what you said is kept.'
              : 'Audio output disconnected. Playback stopped; now using ${ref.read(audioDevicesProvider).outputName}.',
          icon: input ? LucideIcons.micOff : LucideIcons.headphoneOff,
          tone: Tone.caution,
        );
      case EngineEventType.deviceChanged:
        devices.refresh();
        final s = ref.read(audioDevicesProvider);
        EchoToast.show(
          context,
          e.kind == DeviceKind.input
              ? 'Now recording from ${s.inputName}.'
              : 'Now playing through ${s.outputName}.',
          icon: e.kind == DeviceKind.input
              ? LucideIcons.mic
              : LucideIcons.headphones,
        );
      default:
        break;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
