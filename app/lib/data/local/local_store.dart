import 'dart:convert';
import 'dart:typed_data';

import 'package:hive_ce_flutter/hive_flutter.dart';

/// Offline storage built on Hive (a fast key-value database that works on
/// Android, iOS and web). Each resource has its own box; records are stored as
/// JSON strings keyed by id, so no generated type adapters are needed.
class LocalStore {
  static const resources = ['pantry', 'recipes', 'shopping', 'meals'];

  late Box<String> _session;
  late Box<String> _meta;
  late Box<String> _queue;
  final Map<String, Box<String>> _data = {};

  /// [inMemory] is used by automated tests: boxes live in RAM only.
  Future<void> init({bool inMemory = false}) async {
    if (!inMemory) await Hive.initFlutter();
    Future<Box<String>> open(String name) => inMemory ? Hive.openBox<String>(name, bytes: Uint8List(0)) : Hive.openBox<String>(name);
    _session = await open('session');
    _meta = await open('meta');
    _queue = await open('sync_queue');
    for (final r in resources) {
      _data[r] = await open('data_$r');
    }
  }

  // ---------------- Records ----------------
  Box<String> _box(String resource) {
    final b = _data[resource];
    if (b == null) throw ArgumentError('Unknown resource $resource');
    return b;
  }

  List<Map<String, dynamic>> all(String resource) => _box(resource).values.map((s) => jsonDecode(s) as Map<String, dynamic>).toList();

  Map<String, dynamic>? get(String resource, String id) {
    final s = _box(resource).get(id);
    return s == null ? null : jsonDecode(s) as Map<String, dynamic>;
  }

  Future<void> put(String resource, Map<String, dynamic> json) => _box(resource).put(json['id'] as String, jsonEncode(json));

  Future<void> remove(String resource, String id) => _box(resource).delete(id);

  // ---------------- Sync queue ----------------
  Box<String> get queueBox => _queue;

  // ---------------- Meta (sync cursors) ----------------
  int lastPulled(String resource) => int.tryParse(_meta.get('pull_$resource') ?? '') ?? 0;
  Future<void> setLastPulled(String resource, int ts) => _meta.put('pull_$resource', '$ts');

  DateTime? get lastSyncedAt {
    final v = int.tryParse(_meta.get('last_sync') ?? '');
    return v == null ? null : DateTime.fromMillisecondsSinceEpoch(v);
  }

  Future<void> setLastSyncedAt(DateTime t) => _meta.put('last_sync', '${t.millisecondsSinceEpoch}');

  // ---------------- Session ----------------
  String? get token => _session.get('token');
  Map<String, dynamic>? get user {
    final s = _session.get('user');
    return s == null ? null : jsonDecode(s) as Map<String, dynamic>;
  }

  Future<void> saveSession(String token, Map<String, dynamic> user) async {
    await _session.put('token', token);
    await _session.put('user', jsonEncode(user));
  }

  String? get apiUrl => _session.get('api_url');
  Future<void> setApiUrl(String url) => _session.put('api_url', url);

  bool get darkMode => _session.get('dark_mode') == 'true';
  Future<void> setDarkMode(bool v) => _session.put('dark_mode', '$v');

  /// Wipes all user data (used on logout). Keeps device settings such as the API URL.
  Future<void> clearUserData() async {
    await _session.delete('token');
    await _session.delete('user');
    await _meta.clear();
    await _queue.clear();
    for (final b in _data.values) {
      await b.clear();
    }
  }
}
