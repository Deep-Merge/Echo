import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:echo/assist/example_writer.dart';
import 'package:echo/app/clock.dart';
import 'package:echo/app/preferences.dart';
import 'package:echo/data/app_paths.dart';
import 'package:echo/data/database_provider.dart';
import 'package:echo/data/db/database.dart';
import 'package:echo/platform/audio_backend.dart';
import 'package:echo/platform/engine_provider.dart';
import 'package:echo/platform/lesson_player.dart';
import 'package:echo/platform/worker/worker_client.dart';
import 'package:echo/platform/worker/worker_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_audio_backend.dart';
import 'fake_worker.dart';

Future<void> loadGoldenFonts() async {
  Future<void> family(String name, List<String> assets) async {
    final loader = FontLoader(name);
    for (final a in assets) {
      loader.addFont(rootBundle.load(a));
    }
    await loader.load();
  }

  await family('Inter', [for (final w in [400, 500, 600, 700]) 'assets/fonts/inter-$w.ttf']);
  await family('Fraunces', ['assets/fonts/fraunces-500.ttf', 'assets/fonts/fraunces-600.ttf']);
  await family('JetBrains Mono', ['assets/fonts/jetbrains-mono-400.ttf', 'assets/fonts/jetbrains-mono-500.ttf']);
  await family('packages/lucide_icons_flutter/Lucide', ['packages/lucide_icons_flutter/assets/lucide.ttf']);
  await family('packages/lucide_icons_flutter/Lucide600',
      ['packages/lucide_icons_flutter/assets/build_font/LucideVariable-w600.ttf']);
}

/// Ends a test that pumped the app: unmounts it, then lets Drift's
/// zero-delay stream cleanup and a stopping worker's 5 s exit timer run.
Future<void> unmountApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 6));
}

/// The fixed "now" of widget tests.
final goldenNow = DateTime(2026, 12, 17, 20, 30);

/// A fresh in-memory database and data folder for one widget test.
class TestData {
  TestData() : root = Directory.systemTemp.createTempSync('echo_widget_') {
    db = EchoDatabase(NativeDatabase.memory());
    paths = AppPaths(root);
    addTearDown(() {
      // Not awaited: the database was opened inside the widget test's fake
      // clock, and a test that leaves the app mounted keeps a Drift stream
      // open, so waiting here would hang the suite. It is in memory anyway.
      unawaited(db.close());
      try {
        root.deleteSync(recursive: true);
      } catch (_) {}
    });
  }

  final Directory root;
  late final EchoDatabase db;
  late final AppPaths paths;
}

/// Overrides every widget test of the app needs: preferences, no native
/// engine (devices and playback are fakes), a database and data folder.
Future<List<Override>> appOverrides(TestData data, {String theme = 'dark', Map<String, Object> prefs = const {}, LessonPlayer? player, String? apiKey}) async {
  SharedPreferences.setMockInitialValues({'appearance.theme': theme, ...prefs});
  final sp = await SharedPreferences.getInstance();
  return [
    // Wednesday evening, the day D3 started: goldens never depend on today.
    clockProvider.overrideWithValue(() => goldenNow),
    sharedPreferencesProvider.overrideWithValue(sp),
    engineErrorProvider.overrideWithValue(null),
    audioBackendProvider.overrideWithValue(FakeAudioBackend()),
    lessonPlayerProvider.overrideWithValue(player ?? FakeLessonPlayer()),
    // The Anthropic key: never the keychain's or this machine's environment's.
    apiKeyProvider.overrideWith(() => _FixedKey(apiKey)),
    databaseProvider.overrideWithValue(data.db),
    appPathsProvider.overrideWithValue(data.paths),
    // An in-process scripted worker, never the real Python one.
    workerClientProvider.overrideWith((ref) {
      final client = WorkerClient(() async => ScriptedWorker());
      ref.onDispose(client.dispose);
      return client;
    }),
  ];
}

class _FixedKey extends ApiKey {
  _FixedKey(this.key);
  final String? key;
  @override
  Future<String?> build() async => key;
}

/// Records what the Editor asked to play.
class FakeLessonPlayer implements LessonPlayer {
  final played = <(int, int)>[];
  String? loaded;
  @override
  Future<void> load(String path) async => loaded = path;
  @override
  void play(int startUs, int endUs) => played.add((startUs, endUs));
  @override
  void stop() {}
  @override
  bool get isPlaying => false;
  @override
  int? get positionUs => null;
}

/// A speech-like melody for covers: phrases that rise and fall, with pauses.
Float32List sampleContour(int seed, {int points = 96}) {
  final rnd = math.Random(seed);
  final out = Float32List(points);
  var phrase = 0.0, len = 10 + rnd.nextInt(14), pos = 0;
  for (var i = 0; i < points; i++) {
    if (pos >= len) {
      out[i] = double.nan;
      if (pos >= len + 2 + rnd.nextInt(3)) {
        pos = 0;
        len = 10 + rnd.nextInt(14);
        phrase = rnd.nextDouble() * 2 - 1;
      } else {
        pos++;
      }
      continue;
    }
    final t = pos / len;
    out[i] = phrase + 4 * math.sin(t * math.pi) * (1 - t * 0.6) + math.sin(pos * 0.6 + seed) * 0.35;
    pos++;
  }
  return out;
}
