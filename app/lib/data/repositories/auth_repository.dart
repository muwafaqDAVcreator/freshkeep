import '../../core/exceptions.dart';
import '../local/local_store.dart';
import '../models/user.dart';
import '../remote/api_client.dart';

/// Handles sign in / registration against the API and keeps the session
/// (JWT + user profile) in local storage so the app opens offline.
class AuthRepository {
  AuthRepository({required this.api, required this.store});

  final ApiClient api;
  final LocalStore store;

  AppUser? get cachedUser {
    final j = store.user;
    return (store.token != null && j != null) ? AppUser.fromJson(j) : null;
  }

  Future<AppUser> login(String email, String password) => _authenticate('/auth/login', {'email': email.trim(), 'password': password});

  Future<AppUser> register(String name, String email, String password) =>
      _authenticate('/auth/register', {'name': name.trim(), 'email': email.trim(), 'password': password});

  Future<AppUser> _authenticate(String path, Map<String, dynamic> body) async {
    final res = await api.post(path, body);
    if (res is! Map<String, dynamic> || res['token'] is! String || res['user'] is! Map) {
      throw InvalidResponseException();
    }
    final user = AppUser.fromJson(Map<String, dynamic>.from(res['user'] as Map));
    await store.clearUserData(); // never mix data from a previous account
    await store.saveSession(res['token'] as String, user.toJson());
    return user;
  }

  Future<void> logout() => store.clearUserData();
}
