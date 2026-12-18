import 'package:echo_native/echo_native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'engine_provider.dart';

/// The slice of the native engine used by device settings, calibration and
/// event handling. A seam so widgets can be tested without audio hardware.
abstract class AudioBackend {
  List<AudioDevice> devices(DeviceKind kind);
  void setDevice(DeviceKind kind, String? id);
  String currentDeviceName(DeviceKind kind);
  List<EngineEvent> pollEvents();

  int get outputLatencyUs;
  set outputLatencyOverrideUs(int? us);
  Future<LoopbackResult> measureRoundTrip();

  void openInput();
  void closeInput();
  double get inputLevelDb;
  double get inputNoiseFloorDb;
}

class EngineAudioBackend implements AudioBackend {
  EngineAudioBackend(this._e);
  final EchoEngine _e;

  @override
  List<AudioDevice> devices(DeviceKind kind) => _e.devices(kind);
  @override
  void setDevice(DeviceKind kind, String? id) => _e.setDevice(kind, id);
  @override
  String currentDeviceName(DeviceKind kind) => _e.currentDeviceName(kind);
  @override
  List<EngineEvent> pollEvents() => _e.pollEvents();
  @override
  int get outputLatencyUs => _e.outputLatencyUs;
  @override
  set outputLatencyOverrideUs(int? us) => _e.outputLatencyOverrideUs = us;
  @override
  Future<LoopbackResult> measureRoundTrip() => _e.measureRoundTrip();
  @override
  void openInput() => _e.openInput();
  @override
  void closeInput() => _e.closeInput();
  @override
  double get inputLevelDb => _e.inputLevelDb;
  @override
  double get inputNoiseFloorDb => _e.inputNoiseFloorDb;
}

/// Null when the native engine failed to start.
final audioBackendProvider = Provider<AudioBackend?>((ref) {
  if (ref.watch(engineErrorProvider) != null) return null;
  return EngineAudioBackend(EchoEngine.instance);
});
