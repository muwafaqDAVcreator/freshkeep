import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../data/local/local_store.dart';

/// Device settings: backend URL and theme. Stored locally, not synced.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._store);
  final LocalStore _store;

  String get apiUrl => _store.apiUrl ?? AppConstants.defaultApiUrl;
  bool get darkMode => _store.darkMode;

  Future<void> setApiUrl(String url) async {
    await _store.setApiUrl(url.trim().replaceAll(RegExp(r'/+$'), ''));
    notifyListeners();
  }

  Future<void> setDarkMode(bool v) async {
    await _store.setDarkMode(v);
    notifyListeners();
  }
}
