import 'dart:async';

import '../../core/exceptions.dart';
import '../local/local_store.dart';
import '../remote/api_client.dart';
import 'sync_queue.dart';

class SyncResult {
  int pushed = 0;
  int pulled = 0;
  int conflicts = 0;
  bool authExpired = false;
  final List<String> errors = [];

  @override
  String toString() => 'pushed=$pushed pulled=$pulled conflicts=$conflicts errors=${errors.length}';
}

/// Two-way synchronisation between the local Hive store and the REST API.
///
///  1. PUSH: send every queued local change (POST / PUT / DELETE).
///     * 2xx        -> remove from queue
///     * 409        -> conflict: the server copy is newer, so it replaces the local copy
///     * 400 / 404  -> the change can never succeed; drop it and report it
///     * 401        -> session expired; stop and ask the user to sign in again
///     * 5xx        -> keep it for the next attempt
///     * no network -> stop; everything stays queued
///  2. PULL: for each resource, GET records changed since the last pull cursor
///     and merge them (skipping records that still have local pending changes).
class SyncService {
  SyncService({required this.store, required this.api, required this.queue});

  final LocalStore store;
  final ApiClient api;
  final SyncQueue queue;

  final _changed = StreamController<String>.broadcast();

  /// Emits a resource name whenever sync changed local data for it, so
  /// view models can reload.
  Stream<String> get changedResources => _changed.stream;

  /// Asks every view model to reload from local storage (after login/logout).
  void notifyAll() => _changed.add('*');

  Future<SyncResult>? _running;

  /// Runs a full sync. Concurrent calls share the same run.
  /// Throws [NetworkException] when the server cannot be reached.
  Future<SyncResult> sync() => _running ??= _sync().whenComplete(() => _running = null);

  Future<SyncResult> _sync() async {
    final result = SyncResult();
    final touched = <String>{};

    await _push(result, touched);
    if (!result.authExpired) await _pull(result, touched);

    touched.forEach(_changed.add);
    if (!result.authExpired) await store.setLastSyncedAt(DateTime.now());
    return result;
  }

  Future<void> _push(SyncResult result, Set<String> touched) async {
    for (final op in queue.pending()) {
      final path = '/${op.resource}/${op.entityId}';
      try {
        switch (op.type) {
          case SyncOpType.create:
            await api.post('/${op.resource}', op.payload);
          case SyncOpType.update:
            await api.put(path, op.payload);
          case SyncOpType.delete:
            await api.delete(path, query: {'updatedAt': '${op.updatedAt}'});
        }
        await queue.remove(op);
        result.pushed++;
      } on ApiException catch (e) {
        if (e.isUnauthorized) {
          result.authExpired = true;
          return;
        }
        if (e.isConflict) {
          final server = e.body?['server'];
          if (server is Map<String, dynamic>) {
            if (server['deleted'] == true) {
              await store.remove(op.resource, op.entityId);
            } else {
              await store.put(op.resource, _clean(server));
            }
            touched.add(op.resource);
          }
          await queue.remove(op);
          result.conflicts++;
        } else if (e.statusCode >= 400 && e.statusCode < 500) {
          await queue.remove(op);
          result.errors.add('${op.resource}: ${e.message}${e.errors.isEmpty ? '' : ' ${e.errors.values.join(', ')}'}');
        } else {
          await queue.markFailed(op, e.message);
          result.errors.add('Server error: ${e.message}');
          return; // server is unhealthy, try again later
        }
      }
      // NetworkException / InvalidResponseException bubble up and abort the sync.
    }
  }

  Future<void> _pull(SyncResult result, Set<String> touched) async {
    for (final resource in LocalStore.resources) {
      final since = store.lastPulled(resource);
      final res = await api.get('/$resource', query: {'since': '$since'});
      if (res is! Map<String, dynamic> || res['items'] is! List) throw InvalidResponseException();

      for (final raw in res['items'] as List) {
        final item = Map<String, dynamic>.from(raw as Map);
        final id = item['id'] as String;
        // Local unsynced change wins for now; it will be pushed next time.
        if (queue.hasPending(resource, id)) continue;

        final local = store.get(resource, id);
        final remoteTs = (item['updatedAt'] as num).toInt();
        final localTs = (local?['updatedAt'] as num?)?.toInt() ?? -1;
        if (item['deleted'] == true) {
          if (local != null) {
            await store.remove(resource, id);
            touched.add(resource);
            result.pulled++;
          }
        } else if (remoteTs >= localTs) {
          await store.put(resource, _clean(item));
          touched.add(resource);
          result.pulled++;
        }
      }
      final serverTime = (res['serverTime'] as num?)?.toInt();
      if (serverTime != null) await store.setLastPulled(resource, serverTime);
    }
  }

  Map<String, dynamic> _clean(Map<String, dynamic> m) => Map<String, dynamic>.from(m)
    ..remove('deleted')
    ..remove('syncedAt');
}
