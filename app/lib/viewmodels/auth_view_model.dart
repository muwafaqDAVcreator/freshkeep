import 'package:flutter/foundation.dart';

import '../core/exceptions.dart';
import '../data/models/user.dart';
import '../data/repositories/auth_repository.dart';

enum AuthStatus { authenticated, unauthenticated }

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repo) {
    _user = _repo.cachedUser;
    _status = _user != null ? AuthStatus.authenticated : AuthStatus.unauthenticated;
  }

  final AuthRepository _repo;

  AuthStatus _status = AuthStatus.unauthenticated;
  AppUser? _user;
  bool _busy = false;
  String? _error;
  Map<String, String> _fieldErrors = {};

  AuthStatus get status => _status;
  AppUser? get user => _user;
  bool get busy => _busy;
  String? get error => _error;
  Map<String, String> get fieldErrors => _fieldErrors;
  bool get isLoggedIn => _status == AuthStatus.authenticated;

  Future<bool> login(String email, String password) => _run(() => _repo.login(email, password));

  Future<bool> register(String name, String email, String password) => _run(() => _repo.register(name, email, password));

  Future<bool> _run(Future<AppUser> Function() action) async {
    _busy = true;
    _error = null;
    _fieldErrors = {};
    notifyListeners();
    try {
      _user = await action();
      _status = AuthStatus.authenticated;
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _fieldErrors = e.errors;
      return false;
    } on NetworkException {
      _error = 'You need an internet connection to sign in. Check that the server is running.';
      return false;
    } catch (e) {
      _error = friendlyError(e);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    _fieldErrors = {};
    notifyListeners();
  }

  Future<void> logout({String? reason}) async {
    await _repo.logout();
    _user = null;
    _status = AuthStatus.unauthenticated;
    _error = reason;
    notifyListeners();
  }
}
