import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Reports whether the device has a network interface (Wi-Fi, mobile data...).
/// Having a network does not guarantee the server is reachable, so the sync
/// layer still handles [NetworkException]s.
class ConnectivityService {
  ConnectivityService([Connectivity? connectivity]) : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  static bool _isOnline(List<ConnectivityResult> r) => r.any((x) => x != ConnectivityResult.none);

  Future<bool> isOnline() async {
    try {
      return _isOnline(await _connectivity.checkConnectivity());
    } catch (_) {
      return true; // if the plugin fails, let the API call decide
    }
  }

  Stream<bool> get onStatusChange => _connectivity.onConnectivityChanged.map(_isOnline).distinct();
}
