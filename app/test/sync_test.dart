import 'package:flutter_test/flutter_test.dart';
import 'package:freshkeep/core/exceptions.dart';
import 'package:freshkeep/data/local/local_store.dart';
import 'package:freshkeep/data/models/pantry_item.dart';
import 'package:freshkeep/data/repositories/offline_repository.dart';
import 'package:freshkeep/data/sync/sync_queue.dart';
import 'package:freshkeep/data/sync/sync_service.dart';
import 'package:hive_ce/hive.dart';

import 'helpers/fake_server.dart';

PantryItem milk({int updatedAt = 1, double qty = 1, String name = 'Milk'}) => PantryItem(
  id: 'p1',
  name: name,
  category: 'Dairy',
  location: 'Fridge',
  quantity: qty,
  unit: 'L',
  expiryDate: DateTime(2030, 1, 1),
  updatedAt: updatedAt,
);

void main() {
  late LocalStore store;
  late SyncQueue queue;
  late FakeServer server;
  late SyncService sync;
  late OfflineRepository<PantryItem> repo;

  setUp(() async {
    store = LocalStore();
    await store.init(inMemory: true);
    queue = SyncQueue(store.queueBox);
    server = FakeServer();
    sync = SyncService(store: store, api: server.api, queue: queue);
    repo = OfflineRepository(resource: 'pantry', fromJson: PantryItem.fromJson, store: store, queue: queue);
  });

  tearDown(() => Hive.close());

  test('TC-SYNC-01 item created offline is saved locally and queued', () async {
    server.online = false;
    await repo.create(milk());
    expect(repo.getAll().single.name, 'Milk');
    expect(queue.length, 1);
    await expectLater(sync.sync(), throwsA(isA<NetworkException>()));
    expect(queue.length, 1, reason: 'change must stay queued while offline');
  });

  test('TC-SYNC-02 queued change is uploaded with POST when back online', () async {
    server.online = false;
    await repo.create(milk());
    server.online = true;
    final r = await sync.sync();
    expect(r.pushed, 1);
    expect(queue.isEmpty, isTrue);
    expect(server.data['pantry']!['p1']!['name'], 'Milk');
    expect(server.log.first, 'POST /api/pantry');
  });

  test('TC-SYNC-03 several offline edits coalesce into one request', () async {
    server.online = false;
    await repo.create(milk(updatedAt: 1));
    await repo.update(milk(updatedAt: 2, qty: 2));
    await repo.update(milk(updatedAt: 3, qty: 3));
    expect(queue.length, 1);
    expect(queue.pending().single.type, SyncOpType.create);
    server.online = true;
    await sync.sync();
    expect(server.log.where((l) => !l.startsWith('GET')).length, 1);
    expect(server.data['pantry']!['p1']!['quantity'], 3);
  });

  test('TC-SYNC-04 delete is propagated to the server', () async {
    await repo.create(milk());
    await sync.sync();
    await repo.delete('p1');
    await sync.sync();
    expect(server.data['pantry']!['p1']!['deleted'], isTrue);
    expect(repo.getAll(), isEmpty);
  });

  test('TC-SYNC-05 conflict: newer server copy wins over stale local edit', () async {
    await repo.create(milk(updatedAt: 10));
    await sync.sync();
    // Another device edits it later...
    server.remoteEdit('pantry', milk(updatedAt: 50, name: 'Oat milk').toJson());
    // ...while this device makes an older edit offline.
    await repo.update(milk(updatedAt: 20, name: 'Skimmed milk'));
    final r = await sync.sync();
    expect(r.conflicts, 1);
    expect(repo.getById('p1')!.name, 'Oat milk');
  });

  test('TC-SYNC-06 pull downloads changes made on another device', () async {
    server.remoteEdit('pantry', milk(updatedAt: 5, name: 'Butter').toJson());
    final changed = <String>[];
    sync.changedResources.listen(changed.add);
    final r = await sync.sync();
    expect(r.pulled, 1);
    expect(repo.getById('p1')!.name, 'Butter');
    await Future<void>.delayed(Duration.zero);
    expect(changed, contains('pantry'));
  });
}
