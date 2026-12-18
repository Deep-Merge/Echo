import 'package:echo_native/echo_native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/preferences.dart';
import 'app/window_setup.dart';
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

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        engineErrorProvider.overrideWithValue(engineError),
      ],
      child: const EchoApp(),
    ),
  );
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
