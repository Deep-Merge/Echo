import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridden in main() with the loaded instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) =>
      throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

enum ThemePreference { system, dark, light }

@immutable
class Appearance {
  const Appearance({
    this.theme = ThemePreference.dark,
    this.reduceMotion = false,
  });

  final ThemePreference theme;
  final bool reduceMotion;

  ThemeMode get themeMode => switch (theme) {
    ThemePreference.system => ThemeMode.system,
    ThemePreference.dark => ThemeMode.dark,
    ThemePreference.light => ThemeMode.light,
  };

  Appearance copyWith({ThemePreference? theme, bool? reduceMotion}) =>
      Appearance(
        theme: theme ?? this.theme,
        reduceMotion: reduceMotion ?? this.reduceMotion,
      );
}

class AppearanceNotifier extends Notifier<Appearance> {
  static const _themeKey = 'appearance.theme';
  static const _motionKey = 'appearance.reduceMotion';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  Appearance build() {
    final name = _prefs.getString(_themeKey);
    return Appearance(
      theme: ThemePreference.values.firstWhere(
        (t) => t.name == name,
        orElse: () => ThemePreference.dark,
      ),
      reduceMotion: _prefs.getBool(_motionKey) ?? false,
    );
  }

  void setTheme(ThemePreference theme) {
    state = state.copyWith(theme: theme);
    _prefs.setString(_themeKey, theme.name);
  }

  void setReduceMotion(bool value) {
    state = state.copyWith(reduceMotion: value);
    _prefs.setBool(_motionKey, value);
  }
}

final appearanceProvider = NotifierProvider<AppearanceNotifier, Appearance>(
  AppearanceNotifier.new,
);
