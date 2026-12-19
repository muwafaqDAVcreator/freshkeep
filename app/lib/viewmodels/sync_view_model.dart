import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../core/exceptions.dart';
import '../data/local/local_store.dart';
import '../data/remote/connectivity_service.dart';
import '../data/sync/sync_queue.dart';
import '../data/sync/sync_service.dart';

/// Exposes online/offline and sync status to the UI and decides WHEN to sync:
///  * when the device comes back online,
///  * shortly after any local change (debounced),
///  * every [AppConstants.autoSyncInterval] while signed in,
///  * when the user pulls to refresh / taps "Sync now".
class SyncViewModel extends ChangeNotifier {
  SyncViewModel({
    required this.service,
    required this.queue,
    required this.connectivity,
    required this.store,
    required this.onAuthExpired,
  }) {
    _pending = queue.length;
    _lastSyncedAt = store.lastSyncedAt;
  }

  final SyncService service;
  final SyncQueue queue;
  final ConnectivityService connectivity;
  final LocalStore store;
  final Future<void> Function() onAuthExpired;

  bool _hasNetwork = true;
  bool _serverReachable = true;
  bool _syncing = false;
  int _pending = 0;
  int _conflictsResolved = 0;
  DateTime? _lastSyncedAt;
  String? _lastError;
  bool _active = false;

  StreamSubscription<bool>? _connSub;
  StreamSubscription<int>? _queueSub;
  Timer? _debounce;
  Timer? _periodic;

  bool get isOnline => _hasNetwork && _serverReachable;
  bool get hasNetwork => _hasNetwork;
  bool get isSyncing => _syncing;
  int get pending => _pending;
  int get conflictsResolved => _conflictsResolved;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get lastError => _lastError;

  /// Called once the user is signed in.
  Future<void> start() async {
    if (_active) return;
    _active = true;
    _hasNetwork = await connectivity.isOnline();
    _connSub = connectivity.onStatusChange.listen((online) {
      _hasNetwork = online;
      if (online) _serverReachable = true;
      notifyListeners();
      if (online) syncNow();
    });
    _queueSub = queue.changes.listen((count) {
      _pending = count;
      notifyListeners();
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 800), syncNow);
    });
    _periodic = Timer.periodic(AppConstants.autoSyncInterval, (_) => syncNow());
    notifyListeners();
    unawaited(syncNow());
  }

  /// Called on logout.
  void stop() {
    _active = false;
    _connSub?.cancel();
    _queueSub?.cancel();
    _debounce?.cancel();
    _periodic?.cancel();
    _pending = 0;
    _lastSyncedAt = null;
    _lastError = null;
    notifyListeners();
  }

  /// Returns a short message for the UI (used by "Sync now" / pull-to-refresh).
  Future<String> syncNow() async {
    if (!_active) return 'Not signed in';
    if (!_hasNetwork) {
      _lastError = 'You are offline. Changes are saved on this device.';
      notifyListeners();
      return _lastError!;
    }
    if (_syncing) return 'Sync already in progress';
    _syncing = true;
    notifyListeners();
    try {
      final r = await service.sync();
      _serverReachable = true;
      if (r.authExpired) {
        _syncing = false;
        await onAuthExpired();
        return 'Session expired, please sign in again';
      }
      _conflictsResolved += r.conflicts;
      _lastSyncedAt = store.lastSyncedAt;
      _lastError = r.errors.isEmpty ? null : r.errors.join('\n');
      if (r.errors.isNotEmpty) return 'Synced with ${r.errors.length} problem(s)';
      final bits = <String>[
        if (r.pushed > 0) '${r.pushed} sent',
        if (r.pulled > 0) '${r.pulled} received',
        if (r.conflicts > 0) '${r.conflicts} conflict(s) resolved',
      ];
      return bits.isEmpty ? 'Everything is up to date' : 'Synced: ${bits.join(', ')}';
    } on NetworkException catch (e) {
      _serverReachable = false;
      _lastError = e.message;
      return e.message;
    } catch (e) {
      _lastError = friendlyError(e);
      return _lastError!;
    } finally {
      _syncing = false;
      _pending = queue.length;
      notifyListeners();
    }
  }
}
