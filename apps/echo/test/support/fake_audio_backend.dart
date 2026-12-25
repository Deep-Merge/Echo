import 'package:echo/platform/audio_backend.dart';
import 'package:echo_native/echo_native.dart';

/// In-memory stand-in for the native engine's device layer.
class FakeAudioBackend implements AudioBackend {
  FakeAudioBackend({List<AudioDevice>? outputs, List<AudioDevice>? inputs})
    : outputs = outputs ??
          const [
            AudioDevice(id: 'out-studio', name: 'Studio Monitors (USB Audio)', isDefault: true),
            AudioDevice(id: 'out-bt', name: 'Headphones (Wireless)', isDefault: false),
          ],
      inputs = inputs ??
          const [
            AudioDevice(id: 'in-usb', name: 'Microphone (USB Audio)', isDefault: true),
            AudioDevice(id: 'in-bt', name: 'Headset (Wireless)', isDefault: false),
          ];

  List<AudioDevice> outputs;
  List<AudioDevice> inputs;
  final Map<DeviceKind, String?> selected = {DeviceKind.output: null, DeviceKind.input: null};
  final List<(DeviceKind, String?)> setCalls = [];
  final List<EngineEvent> pending = [];
  int? latencyOverrideUs;
  bool inputOpen = false;
  LoopbackResult? nextLoopback;
  String? loopbackError;

  List<AudioDevice> _list(DeviceKind k) => k == DeviceKind.output ? outputs : inputs;

  @override
  List<AudioDevice> devices(DeviceKind kind) => List.of(_list(kind));

  @override
  void setDevice(DeviceKind kind, String? id) {
    setCalls.add((kind, id));
    if (id != null && !_list(kind).any((d) => d.id == id)) {
      selected[kind] = null;
      throw EchoException('That device is not connected; using the Windows default.');
    }
    selected[kind] = id;
  }

  @override
  String currentDeviceName(DeviceKind kind) {
    final id = selected[kind];
    final list = _list(kind);
    final d = id == null ? list.where((d) => d.isDefault).firstOrNull : list.where((d) => d.id == id).firstOrNull;
    return d?.name ?? '';
  }

  @override
  List<EngineEvent> pollEvents() {
    final out = List.of(pending);
    pending.clear();
    return out;
  }

  @override
  int get outputLatencyUs => 30000;

  @override
  set outputLatencyOverrideUs(int? us) => latencyOverrideUs = us;

  @override
  Future<LoopbackResult> measureRoundTrip() async {
    if (loopbackError != null) throw EchoException(loopbackError!);
    return nextLoopback!;
  }

  @override
  void openInput() => inputOpen = true;
  @override
  void closeInput() => inputOpen = false;
  @override
  double get inputLevelDb => -24;
  @override
  double get inputNoiseFloorDb => -66;
}
