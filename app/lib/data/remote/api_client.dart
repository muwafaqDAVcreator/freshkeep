import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/constants.dart';
import '../../core/exceptions.dart';

/// Thin wrapper around `package:http` that talks to the FreshKeep REST API.
///
/// Responsibilities:
///  * builds URLs from the configurable base URL,
///  * attaches the JWT bearer token,
///  * encodes/decodes JSON,
///  * converts every failure into one of three typed exceptions:
///    [ApiException] (server said no), [NetworkException] (server unreachable)
///    and [InvalidResponseException] (server sent garbage).
class ApiClient {
  ApiClient({required String Function() baseUrl, required String? Function() token, http.Client? client})
    : _baseUrl = baseUrl,
      _token = token,
      _client = client ?? http.Client();

  final String Function() _baseUrl;
  final String? Function() _token;
  final http.Client _client;

  Future<dynamic> get(String path, {Map<String, String>? query}) => _send('GET', path, query: query);
  Future<dynamic> post(String path, Map<String, dynamic> body) => _send('POST', path, body: body);
  Future<dynamic> put(String path, Map<String, dynamic> body) => _send('PUT', path, body: body);
  Future<dynamic> delete(String path, {Map<String, String>? query}) => _send('DELETE', path, query: query);

  Uri _uri(String path, Map<String, String>? query) {
    final base = _baseUrl().replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base/api$path').replace(queryParameters: query);
  }

  Future<dynamic> _send(String method, String path, {Map<String, dynamic>? body, Map<String, String>? query}) async {
    final req = http.Request(method, _uri(path, query));
    req.headers['Accept'] = 'application/json';
    final token = _token();
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      req.headers['Content-Type'] = 'application/json';
      req.body = jsonEncode(body);
    }

    http.Response res;
    try {
      final streamed = await _client.send(req).timeout(AppConstants.requestTimeout);
      res = await http.Response.fromStream(streamed).timeout(AppConstants.requestTimeout);
    } on TimeoutException {
      throw NetworkException('The server took too long to respond.');
    } on http.ClientException {
      throw NetworkException();
    } catch (e) {
      // SocketException / HandshakeException etc. (dart:io is not imported so this also compiles for web)
      throw NetworkException();
    }

    dynamic decoded;
    if (res.body.isNotEmpty) {
      try {
        decoded = jsonDecode(res.body);
      } on FormatException {
        throw InvalidResponseException();
      }
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return decoded;

    final map = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    final errors = <String, String>{};
    if (map['errors'] is Map) {
      (map['errors'] as Map).forEach((k, v) => errors['$k'] = '$v');
    }
    throw ApiException(res.statusCode, map['message'] as String? ?? 'Request failed (${res.statusCode})', errors: errors, body: map);
  }
}
