import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/models/entity.dart';
import '../data/repositories/offline_repository.dart';

const uuid = Uuid();
int nowMs() => DateTime.now().millisecondsSinceEpoch;

/// Shared CRUD logic for every list-based view model.
/// Subclasses add filtering, sorting and domain-specific actions.
abstract class ResourceViewModel<T extends Entity> extends ChangeNotifier {
  ResourceViewModel(this.repo, Stream<String> changedResources) {
    _sub = changedResources.where((r) => r == repo.resource || r == '*').listen((_) => load());
    load();
  }

  final OfflineRepository<T> repo;
  late final StreamSubscription<String> _sub;

  List<T> _items = [];
  List<T> get items => List.unmodifiable(_items);

  /// Override to choose a default order.
  int compare(T a, T b) => b.updatedAt.compareTo(a.updatedAt);

  void load() {
    _items = repo.getAll()..sort(compare);
    notifyListeners();
  }

  T? byId(String id) {
    for (final i in _items) {
      if (i.id == id) return i;
    }
    return null;
  }

  Future<void> create(T item) async {
    await repo.create(item);
    load();
  }

  Future<void> update(T item) async {
    await repo.update(item);
    load();
  }

  Future<void> delete(String id) async {
    await repo.delete(id);
    load();
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
