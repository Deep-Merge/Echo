import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../design/theme.dart';
import '../design/tokens.dart';
import 'preferences.dart';
import 'router.dart';
import 'window_setup.dart';

class EchoApp extends ConsumerStatefulWidget {
  const EchoApp({super.key, this.initialLocation});

  /// Start route; used by golden tests.
  final String? initialLocation;

  @override
  ConsumerState<EchoApp> createState() => _EchoAppState();
}

class _EchoAppState extends ConsumerState<EchoApp> with WidgetsBindingObserver {
  late final GoRouter _router = buildRouter(
    initialLocation: widget.initialLocation,
  );
  bool? _appliedDark;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => setState(() {});

  /// Keeps the Mica tint in step with the active theme.
  void _syncWindowEffect(bool dark) {
    if (_appliedDark == dark || !EchoWindow.chromeEnabled) return;
    _appliedDark = dark;
    EchoWindow.applyEffect(dark: dark).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final appearance = ref.watch(appearanceProvider);
    final platformDark =
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
        Brightness.dark;
    final dark = switch (appearance.themeMode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system => platformDark,
    };
    _syncWindowEffect(dark);
    final reduceMotion =
        appearance.reduceMotion ||
        WidgetsBinding
            .instance
            .platformDispatcher
            .accessibilityFeatures
            .disableAnimations;

    return MaterialApp.router(
      title: 'Echo',
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      themeMode: appearance.themeMode,
      theme: buildEchoThemeData(EchoPalette.light, reduceMotion: reduceMotion),
      darkTheme: buildEchoThemeData(
        EchoPalette.dark,
        reduceMotion: reduceMotion,
      ),
      themeAnimationDuration: reduceMotion ? Duration.zero : Motion.slow,
      themeAnimationCurve: Motion.standard,
    );
  }
}
