import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:freshkeep/data/remote/api_client.dart';
import 'package:freshkeep/data/remote/connectivity_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// In-memory imitation of the FreshKeep REST API (same rules as backend/src/app.js),
/// so sync logic can be tested without a running server.
class FakeServer {
  bool online = true;
  int clock = 1000000;
  final Map<String, Map<String, Map<String, dynamic>>> data = {'pantry': {}, 'recipes': {}, 'shopping': {}, 'meals': {}};
  final List<String> log = [];

  late final ApiClient api = ApiClient(baseUrl: () => 'http://fake', token: () => 'token', client: MockClient(_handle));

  http.Response _json(int code, Object? body) =>
      http.Response(body == null ? '' : jsonEncode(body), code, headers: {'content-type': 'application/json'});

  Future<http.Response> _handle(http.Request req) async {
    if (!online) throw http.ClientException('offline');
    clock++;
    final seg = req.url.pathSegments; // ['api', resource, id?]
    log.add('${req.method} ${req.url.path}');
    if (seg.length >= 3 && seg[1] == 'auth') {
      final b = jsonDecode(req.body) as Map;
      if (b['password'] == 'wrong') return _json(401, {'message': 'Incorrect email or password'});
      return _json(200, {
        'token': 'token',
        'user': {'id': 'u1', 'name': 'Test User', 'email': b['email']},
      });
    }
    final col = data[seg[1]]!;
    final id = seg.length > 2 ? seg[2] : null;
    switch (req.method) {
      case 'GET':
        final since = int.tryParse(req.url.queryParameters['since'] ?? '') ?? 0;
        return _json(200, {'items': col.values.where((r) => (r['syncedAt'] as int) > since).toList(), 'serverTime': clock - 1});
      case 'POST':
        final b = Map<String, dynamic>.from(jsonDecode(req.body) as Map);
        col.putIfAbsent(b['id'] as String, () => {...b, 'deleted': false, 'syncedAt': clock});
        return _json(201, col[b['id']]);
      case 'PUT':
        final b = Map<String, dynamic>.from(jsonDecode(req.body) as Map);
        final cur = col[id];
        if (cur != null && (cur['updatedAt'] as int) > (b['updatedAt'] as int)) {
          return _json(409, {'message': 'Server has a newer version', 'server': cur});
        }
        col[id!] = {...b, 'deleted': false, 'syncedAt': clock};
        return _json(200, col[id]);
      case 'DELETE':
        final cur = col[id];
        if (cur != null) {
          cur['deleted'] = true;
          cur['syncedAt'] = clock;
        }
        return _json(204, null);
    }
    return _json(404, {'message': 'Route not found'});
  }

  /// Simulates another device editing a record directly on the server.
  void remoteEdit(String resource, Map<String, dynamic> record) {
    clock++;
    data[resource]![record['id'] as String] = {...record, 'deleted': false, 'syncedAt': clock};
  }
}

/// Connectivity that tests can switch on and off.
class FakeConnectivity extends ConnectivityService {
  FakeConnectivity() : super(Connectivity());
  bool online = true;

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> get onStatusChange => const Stream.empty();
}
