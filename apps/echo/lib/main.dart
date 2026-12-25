import 'package:echo_native/echo_native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/preferences.dart';
import 'app/window_setup.dart';
import 'link/pc_link.dart';
import 'platform/device.dart';
import 'data/app_paths.dart';
import 'data/database_provider.dart';
import 'data/db/database.dart';
import 'data/jobs/job_runner.dart';
import 'platform/engine_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();

  final prefs = await SharedPreferences.getInstance();
  await EchoWindow.setup(prefs);

  String? engineError;
  try {
    EchoEngine.instance.init();
  } on EchoException catch (e) {
    engineError = e.message;
  }

  final paths = AppPaths(await getApplicationSupportDirectory());
  final container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    engineErrorProvider.overrideWithValue(engineError),
    databaseProvider.overrideWithValue(EchoDatabase.open()),
    appPathsProvider.overrideWithValue(paths),
  ]);

  runApp(UncontrolledProviderScope(container: container, child: const EchoApp()));

  // Imports interrupted by a crash or by closing Echo carry on where they stopped.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    container.read(jobRunnerProvider.notifier).resumeAll();
    // Phones can connect from launch when "Let my phone connect" was left on.
    if (!container.read(isPhoneProvider)) container.read(pcLinkProvider);
  });
}

void _registerFontLicenses() {
  for (final (family, file) in [
    ('Inter', 'OFL-Inter.txt'),
    ('Fraunces', 'OFL-Fraunces.txt'),
    ('JetBrains Mono', 'OFL-JetBrainsMono.txt'),
  ]) {
    LicenseRegistry.addLicense(() async* {
      yield LicenseEntryWithLineBreaks([
        family,
      ], await rootBundle.loadString('assets/fonts/$file'));
    });
  }
}
