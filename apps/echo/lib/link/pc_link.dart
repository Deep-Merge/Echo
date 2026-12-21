// The PC's side of the link, as app state: whether phones may connect, the
// pairing code, this PC's addresses, the paired phones and what they did.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/preferences.dart';
import '../data/app_paths.dart';
import '../data/database_provider.dart';
import '../assist/example_writer.dart';
import '../data/jobs/job_runner.dart';
import '../platform/worker/worker_client.dart';
import '../platform/worker/worker_provider.dart';
import 'link_api.dart';

const _enabledKey = 'link.enabled';
const _phonesKey = 'link.phones';
const _addressKey = 'link.pcAddress';

class PcLinkState {
  const PcLinkState({
    this.enabled = false,
    this.running = false,
    this.code = '',
    this.addresses = const [],
    this.address,
    this.phones = const [],
    this.activity = const [],
    this.error,
  });

  final bool enabled;
  final bool running;
  final String code;

  /// This PC on the local network, e.g. 192.168.1.20.
  final List<String> addresses;

  /// The address to type on the phone: what you saved, else the one found.
  final String? address;
  final List<PairedPhone> phones;

  /// Newest first: (when, phone, what).
  final List<(DateTime, String, String)> activity;
  final String? error;

  PcLinkState copyWith({
    bool? enabled,
    bool? running,
    String? code,
    List<String>? addresses,
    Object? address = _keep,
    List<PairedPhone>? phones,
    List<(DateTime, String, String)>? activity,
    Object? error = _keep,
  }) =>
      PcLinkState(
        enabled: enabled ?? this.enabled,
        running: running ?? this.running,
        code: code ?? this.code,
        addresses: addresses ?? this.addresses,
        address: identical(address, _keep) ? this.address : address as String?,
        phones: phones ?? this.phones,
        activity: activity ?? this.activity,
        error: identical(error, _keep) ? this.error : error as String?,
      );
}

const _keep = Object();

final pcLinkProvider = NotifierProvider<PcLink, PcLinkState>(PcLink.new);

class PcLink extends Notifier<PcLinkState> {
  late LinkPairing _pairing;
  HttpServer? _server;
  RawDatagramSocket? _discovery;

  @override
  PcLinkState build() {
    final prefs = ref.read(sharedPreferencesProvider);
    var phones = <PairedPhone>[];
    try {
      phones = [for (final j in jsonDecode(prefs.getString(_phonesKey) ?? '[]') as List) PairedPhone.fromJson((j as Map).cast())];
    } on Object {
      phones = [];
    }
    _pairing = LinkPairing(phones: phones, onChanged: _changed);
    ref.onDispose(_close);
    final enabled = prefs.getBool(_enabledKey) ?? false;
    if (enabled) Future.microtask(_open);
    return PcLinkState(enabled: enabled, code: _pairing.code, phones: phones, address: prefs.getString(_addressKey));
  }

  void _changed() {
    if (!ref.mounted) return;
    ref.read(sharedPreferencesProvider).setString(_phonesKey, jsonEncode([for (final x in _pairing.phones) x.toJson()]));
    state = state.copyWith(code: _pairing.code, phones: [..._pairing.phones]);
  }

  Future<void> setEnabled(bool on) async {
    await ref.read(sharedPreferencesProvider).setBool(_enabledKey, on);
    state = state.copyWith(enabled: on);
    if (on) {
      await _open();
    } else {
      await _close();
      if (ref.mounted) state = state.copyWith(running: false, error: null);
    }
  }

  /// A fresh pairing code (the old one stops working).
  void newCode() {
    _pairing.newCode();
    state = state.copyWith(code: _pairing.code);
  }

  void forget(PairedPhone phone) => _pairing.forget(phone);

  /// The address shown for the phone, as you typed it; kept for next time.
  /// Empty goes back to the one Echo found.
  void setAddress(String address) {
    final a = address.trim();
    final prefs = ref.read(sharedPreferencesProvider);
    if (a.isEmpty) {
      prefs.remove(_addressKey);
      state = state.copyWith(address: state.addresses.firstOrNull);
    } else {
      prefs.setString(_addressKey, a);
      state = state.copyWith(address: a);
    }
  }

  Future<void> _open() async {
    if (_server != null) return;
    final api = LinkApi(
      db: ref.read(databaseProvider),
      paths: ref.read(appPathsProvider),
      pcName: Platform.localHostname,
      pairing: _pairing,
      analyze: (path, text) async {
        final worker = ref.read(workerClientProvider);
        if (worker == null) throw const WorkerException('worker_unavailable', "Echo's speech worker isn't installed on this PC.");
        return worker.call('take.analyze', {'path': path, 'text': text});
      },
      startImport: (path, title, type) => ref.read(jobRunnerProvider.notifier).startImport(path, title: title, sourceType: type),
      startScript: (set, {lessonId}) => lessonId == null
          ? ref.read(jobRunnerProvider.notifier).startScript(set)
          : ref.read(jobRunnerProvider.notifier).revoice(lessonId, set),
      suggest: ({required phrase, meaning = '', topic = '', existing = const []}) =>
          ref.read(exampleWriterProvider)(phrase: phrase, meaning: meaning, topic: topic, existing: existing),
      onActivity: (phone, what) {
        if (!ref.mounted) return;
        _changed(); // keeps "last seen"
        state = state.copyWith(activity: [(DateTime.now(), phone, what), ...state.activity.take(19)]);
      },
    );
    try {
      final server = await HttpServer.bind(InternetAddress.anyIPv4, linkPort);
      _server = server;
      server.listen(api.handle);
      try {
        _discovery = await listenForDiscovery(Platform.localHostname);
      } on SocketException {
        // Phones can still connect by address.
      }
      final interfaces = [
        for (final i in await NetworkInterface.list(type: InternetAddressType.IPv4))
          for (final a in i.addresses)
            if (!a.isLoopback) (i.name, a.address),
      ];
      final found = lanAddress(interfaces);
      final saved = ref.read(sharedPreferencesProvider).getString(_addressKey);
      if (ref.mounted) {
        state = state.copyWith(
          running: true,
          addresses: [?found],
          address: saved ?? found,
          error: null,
        );
      }
    } on SocketException catch (e) {
      await _close();
      if (ref.mounted) {
        state = state.copyWith(
          running: false,
          error: 'Port $linkPort is busy, so phones can’t connect. Is another Echo open? (${e.osError?.message ?? e.message})',
        );
      }
    }
  }

  Future<void> _close() async {
    _discovery?.close();
    _discovery = null;
    await _server?.close(force: true);
    _server = null;
  }
}
