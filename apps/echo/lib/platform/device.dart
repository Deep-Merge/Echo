// What only the phone's own code can answer (MainActivity.kt, channel
// "echo/device"): the microphone permission and the phone's name.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _channel = MethodChannel('echo/device');

/// True on a phone: the link page shows the phone's side, takes go to the PC
/// for the word check.
final isPhoneProvider = Provider<bool>((ref) => Platform.isAndroid);

/// Asks for the microphone when needed; whether Echo may record.
typedef MicPermission = Future<bool> Function();

final micPermissionProvider = Provider<MicPermission>((ref) {
  return () async {
    if (!Platform.isAndroid) return true;
    try {
      return await _channel.invokeMethod<bool>('microphone') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return true;
    }
  };
});

/// "Pixel 8" on a phone, the computer name on a PC.
Future<String> deviceName() async {
  if (Platform.isAndroid) {
    try {
      final name = await _channel.invokeMethod<String>('name');
      if (name != null && name.trim().isNotEmpty) return name.trim();
    } on Object {
      // Fall through.
    }
    return 'Android phone';
  }
  return Platform.localHostname;
}
