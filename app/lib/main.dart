import 'package:flutter/material.dart';

import 'app.dart';
import 'data/local/local_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = LocalStore();
  await store.init();
  runApp(FreshKeepApp(dependencies: AppDependencies.create(store)));
}
