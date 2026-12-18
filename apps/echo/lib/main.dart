import 'package:echo_native/echo_native.dart';
import 'package:flutter/material.dart';

import 'spike/spike_page.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  String? engineError;
  try {
    EchoEngine.instance.init();
  } on EchoException catch (e) {
    engineError = 'Audio engine unavailable: ${e.message}';
  }
  runApp(EchoApp(engineError: engineError));
}

class EchoApp extends StatelessWidget {
  const EchoApp({super.key, this.engineError});

  final String? engineError;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Echo',
      debugShowCheckedModeBanner: false,
      theme: buildEchoTheme(),
      home: SpikePage(engineError: engineError),
    );
  }
}
