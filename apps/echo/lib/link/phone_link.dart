// The phone's side of the link, as app state: the paired PC, its lessons,
// what is on this phone already, downloads and uploads in flight.

import 'dart:async';
import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/preferences.dart';
import '../data/app_paths.dart';
import '../data/database_provider.dart';
import '../assist/example_writer.dart';
import '../data/lessons/idiom_set.dart';
import '../platform/device.dart';
import 'link_client.dart';

const _pcKey = 'link.pc';
const _addressKey = 'link.lastAddress';

/// Where a PC lesson stands on this phone.
enum LocalState { missing, current, outdated }

class PhoneLinkState {
  const PhoneLinkState({
    this.pc,
    this.online,
    this.lessons,
    this.local = const {},
    this.downloading = const {},
    this.upload,
    this.error,
    this.searching = false,
    this.found,
  });

  /// The paired PC; null before pairing.
  final LinkedPc? pc;

  /// Null until the first check.
  final bool? online;
  final List<RemoteLesson>? lessons;

  /// Lessons on this phone: id -> active revision.
  final Map<String, String?> local;

  /// Lesson id -> 0–1.
  final Map<String, double> downloading;

  /// A file on its way to the PC: (name, 0–1).
  final (String, double)? upload;
  final String? error;
  final bool searching;

  /// PCs found by the last search; null before one.
  final List<FoundPc>? found;

  LocalState localState(RemoteLesson l) => !local.containsKey(l.id)
      ? LocalState.missing
      : local[l.id] == l.revision
          ? LocalState.current
          : LocalState.outdated;

  PhoneLinkState copyWith({
    Object? pc = _keep,
    bool? online,
    Object? lessons = _keep,
    Map<String, String?>? local,
    Map<String, double>? downloading,
    Object? upload = _keep,
    Object? error = _keep,
    bool? searching,
    Object? found = _keep,
  }) =>
      PhoneLinkState(
        pc: identical(pc, _keep) ? this.pc : pc as LinkedPc?,
        online: online ?? this.online,
        lessons: identical(lessons, _keep) ? this.lessons : lessons as List<RemoteLesson>?,
        local: local ?? this.local,
        downloading: downloading ?? this.downloading,
        upload: identical(upload, _keep) ? this.upload : upload as (String, double)?,
        error: identical(error, _keep) ? this.error : error as String?,
        searching: searching ?? this.searching,
        found: identical(found, _keep) ? this.found : found as List<FoundPc>?,
      );
}

const _keep = Object();

/// Looks for Echo PCs on the network; overridable in tests.
final pcDiscoveryProvider = Provider<Future<List<FoundPc>> Function()>((ref) => discoverPcs);

final phoneLinkProvider = NotifierProvider<PhoneLink, PhoneLinkState>(PhoneLink.new);

class PhoneLink extends Notifier<PhoneLinkState> {
  LinkClient? _client;

  /// Files sent from this phone: their lessons download by themselves when ready.
  final _awaiting = <String>{};

  /// Talks to the paired PC; null before pairing.
  LinkClient? get client => _client;

  @override
  PhoneLinkState build() {
    ref.onDispose(() => _client?.close());
    final raw = ref.read(sharedPreferencesProvider).getString(_pcKey);
    LinkedPc? pc;
    try {
      pc = raw == null ? null : LinkedPc.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      pc = null;
    }
    _client = pc == null ? null : LinkClient(pc);
    return PhoneLinkState(pc: pc);
  }

  void _setPc(LinkedPc? pc) {
    _client?.close();
    _client = pc == null ? null : LinkClient(pc);
    final prefs = ref.read(sharedPreferencesProvider);
    if (pc == null) {
      prefs.remove(_pcKey);
    } else {
      prefs.setString(_pcKey, jsonEncode(pc.toJson()));
    }
    state = PhoneLinkState(pc: pc, local: state.local);
  }

  /// Looks for Echo on this Wi-Fi.
  Future<void> search() async {
    state = state.copyWith(searching: true, error: null);
    try {
      final found = await ref.read(pcDiscoveryProvider)();
      if (ref.mounted) state = state.copyWith(searching: false, found: found);
    } on Object catch (e) {
      if (ref.mounted) state = state.copyWith(searching: false, found: const <FoundPc>[], error: "Couldn't search this network: $e");
    }
  }

  /// The PC address typed last (kept between runs), for the address box.
  String get savedAddress => ref.read(sharedPreferencesProvider).getString(_addressKey) ?? state.pc?.host ?? '';

  void saveAddress(String address) => ref.read(sharedPreferencesProvider).setString(_addressKey, address.trim());

  /// Points the paired PC at a new address (the router gave it another).
  Future<void> setAddress(String address) async {
    final pc = state.pc;
    final parts = address.trim().split(':');
    if (pc == null || parts.first.isEmpty) return;
    saveAddress(address);
    _setPc(pc.at(parts.first, parts.length > 1 ? int.tryParse(parts[1]) ?? pc.port : pc.port));
    await refresh();
  }

  /// The PC at [address] ("192.168.1.20" or "192.168.1.20:47821").
  Future<FoundPc?> lookUp(String address) async {
    saveAddress(address);
    final parts = address.trim().split(':');
    final port = parts.length > 1 ? int.tryParse(parts[1]) : null;
    try {
      final pc = await helloPc(parts.first, port: port ?? 47821);
      if (ref.mounted) state = state.copyWith(error: null);
      return pc;
    } on LinkException catch (e) {
      if (ref.mounted) state = state.copyWith(error: e.message);
      return null;
    }
  }

  /// Pairs with [pc]; an error to show, or null when paired.
  Future<String?> pair(FoundPc pc, String code) async {
    try {
      final linked = await pairPc(pc, code, await deviceName());
      if (!ref.mounted) return null;
      saveAddress(pc.port == 47821 ? pc.host : '${pc.host}:${pc.port}');
      _setPc(linked);
      unawaited(refresh());
      return null;
    } on LinkException catch (e) {
      return e.message;
    }
  }

  void forget() => _setPc(null);

  /// The PC's lessons and which are here already. When the PC moved to
  /// another address (a new IP from the router), finds it again by name.
  Future<void> refresh() async {
    await _readLocal();
    final c = _client;
    if (c == null) return;
    try {
      final lessons = await c.lessons();
      if (!ref.mounted) return;
      state = state.copyWith(online: true, lessons: lessons, error: null);
      for (final l in lessons) {
        if (_awaiting.contains(l.id) && l.ready) {
          _awaiting.remove(l.id);
          unawaited(download(l.id));
        } else if (_awaiting.contains(l.id) && l.failed) {
          _awaiting.remove(l.id);
        }
      }
    } on LinkException catch (e) {
      if (!ref.mounted) return;
      if (e.code == 'not_paired') {
        _setPc(null);
        state = state.copyWith(error: e.message);
        return;
      }
      if (e.offline && await _refind()) return refresh();
      if (ref.mounted) state = state.copyWith(online: false, error: e.message);
    }
  }

  Future<bool> _refind() async {
    final pc = state.pc;
    if (pc == null) return false;
    try {
      final match = (await ref.read(pcDiscoveryProvider)()).where((f) => f.name == pc.name && (f.host != pc.host || f.port != pc.port)).firstOrNull;
      if (match == null || !ref.mounted) return false;
      _setPc(pc.at(match.host, match.port));
      return true;
    } on Object {
      return false;
    }
  }

  Future<void> _readLocal() async {
    final db = ref.read(databaseProvider);
    final rows = await db.select(db.lessons).get();
    if (!ref.mounted) return;
    state = state.copyWith(local: {for (final l in rows) l.id: l.activeRevisionId});
  }

  /// Copies a lesson from the PC (or updates it).
  Future<void> download(String id) async {
    final c = _client;
    if (c == null || state.downloading.containsKey(id)) return;
    state = state.copyWith(downloading: {...state.downloading, id: 0});
    try {
      await c.download(id, ref.read(databaseProvider), ref.read(appPathsProvider), onProgress: (f) {
        if (ref.mounted) state = state.copyWith(downloading: {...state.downloading, id: f});
      });
      if (ref.mounted) state = state.copyWith(error: null);
    } on LinkException catch (e) {
      if (ref.mounted) state = state.copyWith(error: e.message);
    } on FormatException catch (e) {
      if (ref.mounted) state = state.copyWith(error: e.message);
    } finally {
      if (ref.mounted) {
        state = state.copyWith(downloading: {...state.downloading}..remove(id));
        await _readLocal();
      }
    }
  }

  /// Every ready lesson that is missing or out of date here.
  Future<void> downloadAll() async {
    for (final l in state.lessons ?? const <RemoteLesson>[]) {
      if (l.ready && state.localState(l) != LocalState.current) await download(l.id);
    }
  }

  /// Sends an audio or video file to the PC to become a lesson; it comes back
  /// here by itself once the PC has prepared it.
  /// Sends [set] to the PC, which voices it and makes it a lesson; the
  /// phone downloads the lesson when it is ready. Throws [LinkException].
  Future<void> sendScript(IdiomSet set, {String? lessonId}) async {
    final c = _client;
    if (c == null) throw const LinkException('not_paired', 'Pair with Echo on your PC first.');
    final id = await c.sendScript(set.toJson(), lessonId: lessonId);
    _awaiting.add(id);
    if (ref.mounted) await refresh();
  }

  /// Example sentences for a phrase: the PC asks Claude with its own key.
  Future<Suggestion> suggest({required String phrase, String meaning = '', String topic = '', List<String> existing = const []}) async {
    final c = _client;
    if (c == null) throw const SuggestException('Pair with Echo on your PC first: it writes the examples.');
    try {
      final j = await c.suggest({'phrase': phrase, 'meaning': meaning, 'topic': topic, 'existing': existing});
      return Suggestion.fromJson(j);
    } on LinkException catch (e) {
      throw SuggestException(e.offline ? "Your PC can't be reached. Open Echo on it, on the same Wi-Fi." : e.message);
    }
  }

  Future<void> upload(XFile file) async {
    final c = _client;
    if (c == null || state.upload != null) return;
    state = state.copyWith(upload: (file.name, 0.0), error: null);
    try {
      final id = await c.upload(file.openRead(), await file.length(), file.name, onProgress: (f) {
        if (ref.mounted) state = state.copyWith(upload: (file.name, f));
      });
      _awaiting.add(id);
      if (!ref.mounted) return;
      state = state.copyWith(upload: null);
      await refresh();
    } on LinkException catch (e) {
      if (ref.mounted) state = state.copyWith(upload: null, error: e.message);
    }
  }
}
