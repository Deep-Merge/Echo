import 'package:echo/app/preferences.dart';
import 'package:echo/platform/audio_backend.dart';
import 'package:echo/platform/audio_devices.dart';
import 'package:echo_native/echo_native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_audio_backend.dart';

Future<(ProviderContainer, FakeAudioBackend, SharedPreferences)> setup([Map<String, Object> prefs = const {}]) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  final fake = FakeAudioBackend();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(p),
      audioBackendProvider.overrideWithValue(fake),
    ],
  );
  addTearDown(c.dispose);
  return (c, fake, p);
}

void main() {
  test('follows the Windows default when nothing is saved', () async {
    final (c, fake, _) = await setup();
    final s = c.read(audioDevicesProvider);
    expect(s.available, isTrue);
    expect(s.outputName, 'Studio Monitors (USB Audio)');
    expect(s.inputName, 'Microphone (USB Audio)');
    expect(s.outputs, hasLength(2));
    expect(fake.selected[DeviceKind.output], isNull);
  });

  test('applies saved devices at startup', () async {
    final (c, fake, _) = await setup({AudioDevicesNotifier.outputKey: 'out-bt'});
    final s = c.read(audioDevicesProvider);
    expect(fake.selected[DeviceKind.output], 'out-bt');
    expect(s.outputName, 'Headphones (Wireless)');
    expect(s.outputFallback, isFalse);
  });

  test('a missing saved device falls back but keeps the choice, then returns', () async {
    final (c, fake, prefs) = await setup({AudioDevicesNotifier.inputKey: 'in-gone'});
    var s = c.read(audioDevicesProvider);
    expect(s.inputFallback, isTrue);
    expect(s.inputName, 'Microphone (USB Audio)');
    expect(prefs.getString(AudioDevicesNotifier.inputKey), 'in-gone');

    fake.inputs = [...fake.inputs, const AudioDevice(id: 'in-gone', name: 'Podcast Mic', isDefault: false)];
    c.read(audioDevicesProvider.notifier).refresh();
    s = c.read(audioDevicesProvider);
    expect(s.inputFallback, isFalse);
    expect(s.inputName, 'Podcast Mic');
  });

  test('device lost switches to the default without forgetting the choice', () async {
    final (c, fake, prefs) = await setup({AudioDevicesNotifier.outputKey: 'out-bt'});
    c.read(audioDevicesProvider);
    fake.outputs = fake.outputs.where((d) => d.id != 'out-bt').toList();
    c.read(audioDevicesProvider.notifier).onDeviceLost(DeviceKind.output);
    final s = c.read(audioDevicesProvider);
    expect(s.outputFallback, isTrue);
    expect(s.outputName, 'Studio Monitors (USB Audio)');
    expect(prefs.getString(AudioDevicesNotifier.outputKey), 'out-bt');
  });

  test('choosing "Windows default" forgets the saved device', () async {
    final (c, fake, prefs) = await setup({AudioDevicesNotifier.outputKey: 'out-bt'});
    c.read(audioDevicesProvider.notifier).select(DeviceKind.output, null);
    expect(prefs.getString(AudioDevicesNotifier.outputKey), isNull);
    expect(fake.selected[DeviceKind.output], isNull);
    expect(c.read(audioDevicesProvider).preferredOutputId, isNull);
  });

  test('Bluetooth headset microphones are recognised', () async {
    final (c, _, _) = await setup({AudioDevicesNotifier.inputKey: 'in-bt'});
    expect(c.read(audioDevicesProvider).inputLooksLikeBluetoothHeadset, isTrue);
    c.read(audioDevicesProvider.notifier).select(DeviceKind.input, 'in-usb');
    expect(c.read(audioDevicesProvider).inputLooksLikeBluetoothHeadset, isFalse);
  });

  group('latency calibration', () {
    test('a steady measurement is stored per device pair and drives the clock', () async {
      final (c, fake, _) = await setup();
      fake.nextLoopback = const LoopbackResult(
          roundTripMs: 41.5, outputLatencyMs: 31.5, spreadMs: 0.2, detected: 6, confidence: 1);
      await c.read(audioDevicesProvider.notifier).calibrate();
      final s = c.read(audioDevicesProvider);
      expect(s.calibration?.roundTripMs, 41.5);
      expect(fake.latencyOverrideUs, 31500);

      // Another pair has no measurement: back to the estimate.
      c.read(audioDevicesProvider.notifier).select(DeviceKind.output, 'out-bt');
      expect(c.read(audioDevicesProvider).calibration, isNull);
      expect(fake.latencyOverrideUs, isNull);

      // Returning to the first pair restores it.
      c.read(audioDevicesProvider.notifier).select(DeviceKind.output, null);
      expect(fake.latencyOverrideUs, 31500);
    });

    test('an unsteady measurement is shown but not used', () async {
      final (c, fake, _) = await setup();
      fake.nextLoopback = const LoopbackResult(
          roundTripMs: 80, outputLatencyMs: 70, spreadMs: 2.5, detected: 4, confidence: 0.4);
      await c.read(audioDevicesProvider.notifier).calibrate();
      final s = c.read(audioDevicesProvider);
      expect(s.calibration?.usable, isFalse);
      expect(fake.latencyOverrideUs, isNull);
      expect(s.calibrationMessage, contains('unsteady'));
    });

    test('a failed measurement explains why and keeps the estimate', () async {
      final (c, fake, _) = await setup();
      fake.loopbackError = 'The microphone did not hear the test clicks.';
      await c.read(audioDevicesProvider.notifier).calibrate();
      final s = c.read(audioDevicesProvider);
      expect(s.calibrationStatus, CalibrationStatus.failed);
      expect(s.calibrationMessage, contains('did not hear'));
      expect(s.calibration, isNull);
    });
  });

  test('without the engine the state is unavailable', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(p),
      audioBackendProvider.overrideWithValue(null),
    ]);
    addTearDown(c.dispose);
    expect(c.read(audioDevicesProvider).available, isFalse);
  });
}
