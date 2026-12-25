import 'dart:async';
import 'dart:convert';

import 'package:echo_native/echo_native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/preferences.dart';
import 'audio_backend.dart';

/// A latency measurement for one speakers + microphone pair.
@immutable
class LatencyCalibration {
  const LatencyCalibration({
    required this.roundTripMs,
    required this.outputMs,
    required this.confidence,
    required this.measuredAt,
  });

  final double roundTripMs;
  final double outputMs;
  final double confidence;
  final DateTime measuredAt;

  /// Below this the measurement is shown but not used for the clock.
  static const minConfidence = 0.6;
  bool get usable => confidence >= minConfidence;

  Map<String, Object> toJson() => {
    'rt': roundTripMs,
    'out': outputMs,
    'conf': confidence,
    'at': measuredAt.toIso8601String(),
  };

  static LatencyCalibration? fromJson(String? s) {
    if (s == null) return null;
    try {
      final m = jsonDecode(s) as Map<String, dynamic>;
      return LatencyCalibration(
        roundTripMs: (m['rt'] as num).toDouble(),
        outputMs: (m['out'] as num).toDouble(),
        confidence: (m['conf'] as num).toDouble(),
        measuredAt: DateTime.parse(m['at'] as String),
      );
    } catch (_) {
      return null;
    }
  }
}

enum CalibrationStatus { idle, running, failed }

@immutable
class AudioDevicesState {
  const AudioDevicesState({
    this.available = false,
    this.outputs = const [],
    this.inputs = const [],
    this.preferredOutputId,
    this.preferredInputId,
    this.outputName = '',
    this.inputName = '',
    this.outputFallback = false,
    this.inputFallback = false,
    this.estimatedLatencyMs = 0,
    this.calibration,
    this.calibrationStatus = CalibrationStatus.idle,
    this.calibrationMessage,
  });

  /// False when the native engine is not running.
  final bool available;
  final List<AudioDevice> outputs;
  final List<AudioDevice> inputs;

  /// Saved choice; null follows the Windows default.
  final String? preferredOutputId;
  final String? preferredInputId;

  /// Device actually in use.
  final String outputName;
  final String inputName;

  /// The preferred device is missing and the Windows default is in use.
  final bool outputFallback;
  final bool inputFallback;

  final double estimatedLatencyMs;
  final LatencyCalibration? calibration;
  final CalibrationStatus calibrationStatus;
  final String? calibrationMessage;

  /// Bluetooth headset microphones switch headphones to call quality (HFP).
  bool get inputLooksLikeBluetoothHeadset {
    final n = inputName.toLowerCase();
    return n.contains('hands-free') || n.startsWith('headset (');
  }

  AudioDevicesState copyWith({
    List<AudioDevice>? outputs,
    List<AudioDevice>? inputs,
    String? Function()? preferredOutputId,
    String? Function()? preferredInputId,
    String? outputName,
    String? inputName,
    bool? outputFallback,
    bool? inputFallback,
    double? estimatedLatencyMs,
    LatencyCalibration? Function()? calibration,
    CalibrationStatus? calibrationStatus,
    String? Function()? calibrationMessage,
  }) => AudioDevicesState(
    available: available,
    outputs: outputs ?? this.outputs,
    inputs: inputs ?? this.inputs,
    preferredOutputId: preferredOutputId != null ? preferredOutputId() : this.preferredOutputId,
    preferredInputId: preferredInputId != null ? preferredInputId() : this.preferredInputId,
    outputName: outputName ?? this.outputName,
    inputName: inputName ?? this.inputName,
    outputFallback: outputFallback ?? this.outputFallback,
    inputFallback: inputFallback ?? this.inputFallback,
    estimatedLatencyMs: estimatedLatencyMs ?? this.estimatedLatencyMs,
    calibration: calibration != null ? calibration() : this.calibration,
    calibrationStatus: calibrationStatus ?? this.calibrationStatus,
    calibrationMessage: calibrationMessage != null ? calibrationMessage() : this.calibrationMessage,
  );
}

/// Device choice, fallback when a device disappears, and latency calibration
/// per device pair. Choices persist by device id; a missing device never
/// erases the saved choice, so it is picked up again when reconnected.
class AudioDevicesNotifier extends Notifier<AudioDevicesState> {
  static const outputKey = 'audio.output';
  static const inputKey = 'audio.input';
  static const _latencyPrefix = 'audio.latency.';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);
  AudioBackend? get _backend => ref.read(audioBackendProvider);
  Timer? _reconnectTimer;

  @override
  AudioDevicesState build() {
    ref.onDispose(() => _reconnectTimer?.cancel());
    final backend = ref.watch(audioBackendProvider);
    if (backend == null) return const AudioDevicesState();
    var s = AudioDevicesState(
      available: true,
      preferredOutputId: _prefs.getString(outputKey),
      preferredInputId: _prefs.getString(inputKey),
    );
    s = _apply(backend, s, DeviceKind.output);
    s = _apply(backend, s, DeviceKind.input);
    s = _withLists(backend, s);
    return _withCalibration(backend, s);
  }

  // Selects the preferred device (or default) and records whether it fell back.
  AudioDevicesState _apply(AudioBackend b, AudioDevicesState s, DeviceKind kind) {
    final id = kind == DeviceKind.output ? s.preferredOutputId : s.preferredInputId;
    var fallback = false;
    try {
      b.setDevice(kind, id);
    } on EchoException {
      fallback = id != null;
    }
    return kind == DeviceKind.output ? s.copyWith(outputFallback: fallback) : s.copyWith(inputFallback: fallback);
  }

  AudioDevicesState _withLists(AudioBackend b, AudioDevicesState s) => s.copyWith(
    outputs: b.devices(DeviceKind.output),
    inputs: b.devices(DeviceKind.input),
    outputName: b.currentDeviceName(DeviceKind.output),
    inputName: b.currentDeviceName(DeviceKind.input),
    estimatedLatencyMs: b.outputLatencyUs / 1000,
  );

  String _pairKey(AudioDevicesState s) => '$_latencyPrefix${s.outputName}|${s.inputName}';

  AudioDevicesState _withCalibration(AudioBackend b, AudioDevicesState s) {
    final cal = LatencyCalibration.fromJson(_prefs.getString(_pairKey(s)));
    b.outputLatencyOverrideUs = cal != null && cal.usable ? (cal.outputMs * 1000).round() : null;
    _scheduleReconnect(s);
    return s.copyWith(calibration: () => cal);
  }

  // While a saved device is missing, look for it every few seconds.
  void _scheduleReconnect(AudioDevicesState s) {
    final waiting = s.outputFallback || s.inputFallback;
    if (!waiting) {
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
    } else {
      _reconnectTimer ??= Timer.periodic(const Duration(seconds: 4), (_) => refresh());
    }
  }

  /// Re-lists devices; switches back to a saved device that reappeared.
  void refresh() {
    final b = _backend;
    if (b == null) return;
    var s = state;
    if (s.outputFallback && b.devices(DeviceKind.output).any((d) => d.id == s.preferredOutputId)) {
      s = _apply(b, s, DeviceKind.output);
    }
    if (s.inputFallback && b.devices(DeviceKind.input).any((d) => d.id == s.preferredInputId)) {
      s = _apply(b, s, DeviceKind.input);
    }
    s = _withLists(b, s);
    state = _withCalibration(b, s);
  }

  /// Chooses a device; null follows the Windows default.
  void select(DeviceKind kind, String? id) {
    final b = _backend;
    if (b == null) return;
    final key = kind == DeviceKind.output ? outputKey : inputKey;
    if (id == null) {
      _prefs.remove(key);
    } else {
      _prefs.setString(key, id);
    }
    var s = kind == DeviceKind.output
        ? state.copyWith(preferredOutputId: () => id)
        : state.copyWith(preferredInputId: () => id);
    s = _apply(b, s, kind);
    s = _withLists(b, s);
    state = _withCalibration(b, s.copyWith(calibrationStatus: CalibrationStatus.idle, calibrationMessage: () => null));
  }

  /// A device disappeared: keep the saved choice, use the Windows default meanwhile.
  void onDeviceLost(DeviceKind kind) {
    final b = _backend;
    if (b == null) return;
    try {
      b.setDevice(kind, null);
    } on EchoException {
      // Still recording: the take is finished first, then the device switches.
    }
    final preferred = kind == DeviceKind.output ? state.preferredOutputId : state.preferredInputId;
    var s = kind == DeviceKind.output
        ? state.copyWith(outputFallback: preferred != null)
        : state.copyWith(inputFallback: preferred != null);
    s = _withLists(b, s);
    state = _withCalibration(b, s);
  }

  /// Measures speakers-to-microphone latency and stores it for this pair.
  Future<void> calibrate() async {
    final b = _backend;
    if (b == null || state.calibrationStatus == CalibrationStatus.running) return;
    state = state.copyWith(calibrationStatus: CalibrationStatus.running, calibrationMessage: () => null);
    try {
      final r = await b.measureRoundTrip();
      final cal = LatencyCalibration(
        roundTripMs: r.roundTripMs,
        outputMs: r.outputLatencyMs,
        confidence: r.confidence,
        measuredAt: DateTime.now(),
      );
      await _prefs.setString(_pairKey(state), jsonEncode(cal.toJson()));
      state = _withCalibration(b, state.copyWith(calibrationStatus: CalibrationStatus.idle));
      if (!cal.usable) {
        state = state.copyWith(
          calibrationMessage: () => 'The result was unsteady, so Echo keeps using its estimate. Try again in a quiet room.',
        );
      }
    } on EchoException catch (e) {
      state = state.copyWith(calibrationStatus: CalibrationStatus.failed, calibrationMessage: () => e.message);
    }
  }

  /// Forgets the measurement for the current pair.
  void clearCalibration() {
    final b = _backend;
    if (b == null) return;
    _prefs.remove(_pairKey(state));
    state = _withCalibration(b, state.copyWith(calibrationMessage: () => null));
  }
}

final audioDevicesProvider = NotifierProvider<AudioDevicesNotifier, AudioDevicesState>(AudioDevicesNotifier.new);
