import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'data/local/local_store.dart';
import 'data/models/entity.dart';
import 'data/models/meal_plan.dart';
import 'data/models/pantry_item.dart';
import 'data/models/recipe.dart';
import 'data/models/shopping_item.dart';
import 'data/remote/api_client.dart';
import 'data/remote/connectivity_service.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/offline_repository.dart';
import 'data/sync/sync_queue.dart';
import 'data/sync/sync_service.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/meal_plan_view_model.dart';
import 'viewmodels/pantry_view_model.dart';
import 'viewmodels/recipe_view_model.dart';
import 'viewmodels/settings_view_model.dart';
import 'viewmodels/shopping_view_model.dart';
import 'viewmodels/sync_view_model.dart';
import 'views/screens/auth/login_screen.dart';
import 'views/screens/home_shell.dart';

/// Composition root: builds every layer once and wires them together.
///
///   View (widgets)  ->  ViewModel (ChangeNotifier)  ->  Repository  ->  LocalStore (Hive)
///                                                                    \-> SyncQueue -> SyncService -> ApiClient -> REST API
class AppDependencies {
  AppDependencies._({
    required this.store,
    required this.api,
    required this.syncService,
    required this.auth,
    required this.sync,
    required this.settings,
    required this.pantry,
    required this.recipes,
    required this.shopping,
    required this.meals,
  });

  final LocalStore store;
  final ApiClient api;
  final SyncService syncService;
  final AuthViewModel auth;
  final SyncViewModel sync;
  final SettingsViewModel settings;
  final PantryViewModel pantry;
  final RecipeViewModel recipes;
  final ShoppingViewModel shopping;
  final MealPlanViewModel meals;

  factory AppDependencies.create(LocalStore store, {ConnectivityService? connectivity, ApiClient? apiClient}) {
    final queue = SyncQueue(store.queueBox);
    final api = apiClient ?? ApiClient(baseUrl: () => store.apiUrl ?? AppConstants.defaultApiUrl, token: () => store.token);
    final syncService = SyncService(store: store, api: api, queue: queue);
    final changes = syncService.changedResources;

    OfflineRepository<T> repo<T extends Entity>(String r, T Function(Map<String, dynamic>) f) =>
        OfflineRepository<T>(resource: r, fromJson: f, store: store, queue: queue);

    final auth = AuthViewModel(AuthRepository(api: api, store: store));
    final sync = SyncViewModel(
      service: syncService,
      queue: queue,
      connectivity: connectivity ?? ConnectivityService(),
      store: store,
      onAuthExpired: () => auth.logout(reason: 'Your session expired. Please sign in again.'),
    );

    // React to sign in / sign out: reload all lists and start/stop syncing.
    var wasLoggedIn = auth.isLoggedIn;
    auth.addListener(() {
      if (auth.isLoggedIn == wasLoggedIn) return;
      wasLoggedIn = auth.isLoggedIn;
      syncService.notifyAll();
      wasLoggedIn ? sync.start() : sync.stop();
    });
    if (auth.isLoggedIn) sync.start();

    return AppDependencies._(
      store: store,
      api: api,
      syncService: syncService,
      auth: auth,
      sync: sync,
      settings: SettingsViewModel(store),
      pantry: PantryViewModel(repo<PantryItem>('pantry', PantryItem.fromJson), changes),
      recipes: RecipeViewModel(repo<Recipe>('recipes', Recipe.fromJson), changes),
      shopping: ShoppingViewModel(repo<ShoppingItem>('shopping', ShoppingItem.fromJson), changes),
      meals: MealPlanViewModel(repo<MealPlan>('meals', MealPlan.fromJson), changes),
    );
  }
}

class FreshKeepApp extends StatelessWidget {
  const FreshKeepApp({super.key, required this.dependencies});
  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    final d = dependencies;
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: d.api),
        ChangeNotifierProvider.value(value: d.auth),
        ChangeNotifierProvider.value(value: d.sync),
        ChangeNotifierProvider.value(value: d.settings),
        ChangeNotifierProvider.value(value: d.pantry),
        ChangeNotifierProvider.value(value: d.recipes),
        ChangeNotifierProvider.value(value: d.shopping),
        ChangeNotifierProvider.value(value: d.meals),
      ],
      child: Consumer<SettingsViewModel>(
        builder: (context, settings, _) => MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: const AuthGate(),
        ),
      ),
    );
  }
}

/// Shows the login flow or the main app depending on the session.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.select<AuthViewModel, bool>((a) => a.isLoggedIn);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: loggedIn ? const HomeShell(key: ValueKey('home')) : const LoginScreen(key: ValueKey('login')),
    );
  }
}
