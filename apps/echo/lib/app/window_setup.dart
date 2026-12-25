import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_acrylic/flutter_acrylic.dart' as acrylic;
import 'package:screen_retriever/screen_retriever.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import '../design/tokens.dart';

/// Frameless window with custom chrome, Windows 11 Mica, and size/position/
/// maximized state restored between launches (Implementation Plan §2.6).
class EchoWindow {
  EchoWindow._();

  static bool micaEnabled = false;

  /// True once the native frameless window is set up; false in tests, where
  /// caption buttons and window APIs are unavailable.
  static bool chromeEnabled = false;
  static _WindowStateSaver? _saver;

  static const _kX = 'window.x',
      _kY = 'window.y',
      _kW = 'window.w',
      _kH = 'window.h';
  static const _kMax = 'window.maximized';

  static Future<void> setup(SharedPreferences prefs) async {
    if (!Platform.isWindows) return;
    await acrylic.Window.initialize();
    await windowManager.ensureInitialized();

    final w = prefs.getDouble(_kW), h = prefs.getDouble(_kH);
    final x = prefs.getDouble(_kX), y = prefs.getDouble(_kY);
    final size = (w != null && h != null)
        ? Size(
            w.clamp(Layout.minWindowWidth, 10000),
            h.clamp(Layout.minWindowHeight, 10000),
          )
        : const Size(1440, 900);

    final options = WindowOptions(
      size: size,
      minimumSize: const Size(Layout.minWindowWidth, Layout.minWindowHeight),
      center: x == null || y == null,
      backgroundColor: Colors.transparent,
      titleBarStyle: TitleBarStyle.hidden,
      title: 'Echo',
    );
    await windowManager.waitUntilReadyToShow(options, () async {
      if (x != null &&
          y != null &&
          await _isOnScreen(Rect.fromLTWH(x, y, size.width, size.height))) {
        await windowManager.setPosition(Offset(x, y));
      }
      if (prefs.getBool(_kMax) ?? false) await windowManager.maximize();
      await windowManager.show();
      await windowManager.focus();
    });
    chromeEnabled = true;
    _saver = _WindowStateSaver(prefs);
    windowManager.addListener(_saver!);
  }

  /// Applies Mica matching the theme. Falls back to an opaque window when the
  /// OS does not support it (Windows 10).
  static Future<void> applyEffect({required bool dark}) async {
    if (!Platform.isWindows) return;
    try {
      await acrylic.Window.setEffect(
        effect: acrylic.WindowEffect.mica,
        dark: dark,
      );
      micaEnabled = _supportsMica();
    } catch (_) {
      micaEnabled = false;
    }
  }

  static bool _supportsMica() {
    // Windows 11 is build 22000+; OperatingSystem.operatingSystemVersion
    // contains e.g. "Windows 10 Pro" 10.0 (Build 26300).
    final m = RegExp(
      r'Build (\d+)',
    ).firstMatch(Platform.operatingSystemVersion);
    return m != null && int.parse(m.group(1)!) >= 22000;
  }

  /// True when the title-bar area of [r] lies on a connected monitor's work
  /// area, so a window saved on a now-disconnected monitor is re-centered.
  static Future<bool> _isOnScreen(Rect r) async {
    try {
      final displays = await screenRetriever.getAllDisplays();
      final grip = Rect.fromLTWH(
        r.left + 40,
        r.top,
        (r.width - 80).clamp(1, 400),
        Layout.titleBarHeight,
      );
      for (final d in displays) {
        final origin = d.visiblePosition ?? Offset.zero;
        final area = origin & (d.visibleSize ?? d.size);
        if (area.overlaps(grip)) return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}

class _WindowStateSaver with WindowListener {
  _WindowStateSaver(this.prefs);
  final SharedPreferences prefs;
  Timer? _debounce;

  void _save() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      final maximized = await windowManager.isMaximized();
      await prefs.setBool(EchoWindow._kMax, maximized);
      if (maximized) return; // keep the restored bounds
      final b = await windowManager.getBounds();
      await prefs.setDouble(EchoWindow._kX, b.left);
      await prefs.setDouble(EchoWindow._kY, b.top);
      await prefs.setDouble(EchoWindow._kW, b.width);
      await prefs.setDouble(EchoWindow._kH, b.height);
    });
  }

  @override
  void onWindowResized() => _save();
  @override
  void onWindowMoved() => _save();
  @override
  void onWindowMaximize() => _save();
  @override
  void onWindowUnmaximize() => _save();
}
