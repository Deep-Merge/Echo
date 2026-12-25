import 'dart:io';

import 'package:echo/platform/reference_slot.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  setUp(() {
    ReferenceSlot.forget();
    dir = Directory.systemTemp.createTempSync('echo_slot_');
    addTearDown(() => dir.deleteSync(recursive: true));
  });

  test('a lesson voiced again is loaded again, though its path is the same', () async {
    final audio = File(p.join(dir.path, 'audio.wav'))..writeAsBytesSync(List.filled(48000, 0)); // 1.5 s
    var loads = 0, stops = 0;
    Future<void> load() => ReferenceSlot.load(audio.path, loadFile: () async => loads++, stop: () => stops++);

    await load();
    await load();
    expect((loads, stops), (1, 1), reason: 'the same file stays loaded');

    audio.writeAsBytesSync(List.filled(619416, 0)); // the new voicing, 19 s
    await load();
    expect(loads, 2);
  });

  test('another file loaded into the slot (the Editor, the audio lab) means loading again', () async {
    final a = File(p.join(dir.path, 'a.wav'))..writeAsBytesSync([1]);
    final b = File(p.join(dir.path, 'b.wav'))..writeAsBytesSync([2]);
    final loaded = <String>[];
    Future<void> load(File f) => ReferenceSlot.load(f.path, loadFile: () async => loaded.add(p.basename(f.path)), stop: () {});

    await load(a);
    await load(b);
    await load(a);
    ReferenceSlot.forget();
    await load(a);
    expect(loaded, ['a.wav', 'b.wav', 'a.wav', 'a.wav']);
  });

  test('a failed load is tried again next time', () async {
    final a = File(p.join(dir.path, 'a.wav'))..writeAsBytesSync([1]);
    var tries = 0;
    Future<void> load() => ReferenceSlot.load(
      a.path,
      loadFile: () async {
        if (++tries == 1) throw StateError('decode failed');
      },
      stop: () {},
    );
    await expectLater(load(), throwsStateError);
    await load();
    expect(tries, 2);
  });
}
