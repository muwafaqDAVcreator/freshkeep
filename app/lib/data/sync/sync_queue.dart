import 'dart:async';
import 'dart:convert';

import 'package:hive_ce/hive.dart';

enum SyncOpType { create, update, delete }

/// One pending change that still has to be sent to the server.
class SyncOp {
  SyncOp({
    required this.resource,
    required this.entityId,
    required this.type,
    required this.payload,
    required this.updatedAt,
    required this.seq,
    this.attempts = 0,
    this.lastError,
  });

  final String resource;
  final String entityId;
  final SyncOpType type;
  final Map<String, dynamic> payload;
  final int updatedAt;

  /// Order in which the op was first queued, so changes reach the server in order.
  final int seq;
  final int attempts;
  final String? lastError;

  String get key => '$resource:$entityId';

  SyncOp copyWith({SyncOpType? type, Map<String, dynamic>? payload, int? updatedAt, int? attempts, String? lastError}) => SyncOp(
    resource: resource,
    entityId: entityId,
    type: type ?? this.type,
    payload: payload ?? this.payload,
    updatedAt: updatedAt ?? this.updatedAt,
    seq: seq,
    attempts: attempts ?? this.attempts,
    lastError: lastError ?? this.lastError,
  );

  Map<String, dynamic> toJson() => {
    'resource': resource,
    'entityId': entityId,
    'type': type.name,
    'payload': payload,
    'updatedAt': updatedAt,
    'seq': seq,
    'attempts': attempts,
    'lastError': lastError,
  };

  factory SyncOp.fromJson(Map<String, dynamic> j) => SyncOp(
    resource: j['resource'] as String,
    entityId: j['entityId'] as String,
    type: SyncOpType.values.byName(j['type'] as String),
    payload: Map<String, dynamic>.from(j['payload'] as Map),
    updatedAt: j['updatedAt'] as int,
    seq: j['seq'] as int,
    attempts: j['attempts'] as int? ?? 0,
    lastError: j['lastError'] as String?,
  );
}

/// Persistent "outbox" of changes made while offline (or not yet synced).
///
/// There is at most ONE op per record: new changes are merged into the
/// existing op ("coalescing"), so editing an item 10 times offline results in
/// a single request when the connection returns.
class SyncQueue {
  SyncQueue(this._box);

  final Box<String> _box;
  final _changes = StreamController<int>.broadcast();
  int _seqCounter = 0;

  /// Emits the number of pending ops whenever the queue changes.
  Stream<int> get changes => _changes.stream;
  int get length => _box.length;
  bool get isEmpty => _box.isEmpty;

  bool hasPending(String resource, String id) => _box.containsKey('$resource:$id');

  List<SyncOp> pending() {
    final ops = _box.values.map((s) => SyncOp.fromJson(jsonDecode(s) as Map<String, dynamic>)).toList();
    ops.sort((a, b) => a.seq.compareTo(b.seq));
    return ops;
  }

  Future<void> enqueue(String resource, SyncOpType type, Map<String, dynamic> payload) async {
    final id = payload['id'] as String;
    final updatedAt = payload['updatedAt'] as int;
    final key = '$resource:$id';
    final existingRaw = _box.get(key);

    SyncOp op;
    if (existingRaw == null) {
      op = SyncOp(
        resource: resource,
        entityId: id,
        type: type,
        payload: payload,
        updatedAt: updatedAt,
        seq: DateTime.now().microsecondsSinceEpoch * 10 + (_seqCounter++ % 10),
      );
    } else {
      final existing = SyncOp.fromJson(jsonDecode(existingRaw) as Map<String, dynamic>);
      // A record created offline and then edited is still a "create" for the server.
      final mergedType = (existing.type == SyncOpType.create && type == SyncOpType.update) ? SyncOpType.create : type;
      op = existing.copyWith(type: mergedType, payload: payload, updatedAt: updatedAt, attempts: 0);
    }
    await _box.put(key, jsonEncode(op.toJson()));
    _changes.add(_box.length);
  }

  Future<void> remove(SyncOp op) async {
    await _box.delete(op.key);
    _changes.add(_box.length);
  }

  Future<void> markFailed(SyncOp op, String error) =>
      _box.put(op.key, jsonEncode(op.copyWith(attempts: op.attempts + 1, lastError: error).toJson()));

  Future<void> clear() async {
    await _box.clear();
    _changes.add(0);
  }
}
