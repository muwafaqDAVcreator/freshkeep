import '../local/local_store.dart';
import '../models/entity.dart';
import '../sync/sync_queue.dart';

/// Generic offline-first repository used for every resource.
///
/// Reads always come from the local store (instant, works offline).
/// Writes go to the local store first and are then queued for the server;
/// the [SyncService] sends them when a connection is available.
/// View models never talk to the network directly.
class OfflineRepository<T extends Entity> {
  OfflineRepository({required this.resource, required this.fromJson, required this.store, required this.queue});

  final String resource;
  final T Function(Map<String, dynamic>) fromJson;
  final LocalStore store;
  final SyncQueue queue;

  List<T> getAll() => store.all(resource).map(fromJson).toList();

  T? getById(String id) {
    final j = store.get(resource, id);
    return j == null ? null : fromJson(j);
  }

  Future<void> create(T item) async {
    final json = item.toJson();
    await store.put(resource, json);
    await queue.enqueue(resource, SyncOpType.create, json);
  }

  Future<void> update(T item) async {
    final json = item.toJson();
    await store.put(resource, json);
    await queue.enqueue(resource, SyncOpType.update, json);
  }

  Future<void> delete(String id) async {
    await store.remove(resource, id);
    await queue.enqueue(resource, SyncOpType.delete, {'id': id, 'updatedAt': DateTime.now().millisecondsSinceEpoch});
  }
}
