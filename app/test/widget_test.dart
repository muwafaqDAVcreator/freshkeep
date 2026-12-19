import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:freshkeep/app.dart';
import 'package:freshkeep/data/local/local_store.dart';
import 'package:hive_ce/hive.dart';

import 'helpers/fake_server.dart';

void main() {
  late LocalStore store;
  late FakeServer server;

  Future<AppDependencies> boot(WidgetTester tester, {bool loggedIn = false}) async {
    store = LocalStore();
    await tester.runAsync(() => store.init(inMemory: true));
    if (loggedIn) {
      await tester.runAsync(() => store.saveSession('token', {'id': 'u1', 'name': 'Test User', 'email': 't@x.com'}));
    }
    server = FakeServer();
    final deps = AppDependencies.create(store, connectivity: FakeConnectivity(), apiClient: server.api);
    await tester.pumpWidget(FreshKeepApp(dependencies: deps));
    await tester.pumpAndSettle();
    return deps;
  }

  tearDown(() async {
    await Hive.close();
  });

  testWidgets('TC-UI-01 login form shows validation errors', (tester) async {
    await boot(tester);
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pump();
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('login_email')), 'not-an-email');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pump();
    expect(find.text('Enter a valid email address'), findsOneWidget);
  });

  testWidgets('TC-UI-02 successful login opens the dashboard', (tester) async {
    await boot(tester);
    await tester.enterText(find.byKey(const Key('login_email')), 't@x.com');
    await tester.enterText(find.byKey(const Key('login_password')), 'secret1');
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('login_submit')));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(find.text('Pantry health'), findsOneWidget);
    expect(find.text('Test'), findsOneWidget); // first name in the greeting
  });

  testWidgets('TC-UI-03 add pantry item: validation, save and list update', (tester) async {
    // Tall phone-sized viewport so the whole form fits on screen.
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final deps = await boot(tester, loggedIn: true);
    deps.sync.stop(); // keep this test focused on the UI (no background sync timers)

    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Pantry')));
    await tester.pumpAndSettle();
    expect(find.text('Your pantry is empty'), findsOneWidget);

    await tester.tap(find.text('Add item'));
    await tester.pumpAndSettle();

    // Empty name is rejected
    await tester.tap(find.byKey(const Key('pantry_save')));
    await tester.pump();
    expect(find.text('Name is required'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('pantry_name')), 'Greek yoghurt');
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('pantry_save')));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle(const Duration(seconds: 5));

    expect(find.text('Greek yoghurt'), findsOneWidget);
    expect(deps.pantry.items.single.name, 'Greek yoghurt');
    expect(store.queueBox.length, 1, reason: 'new item is queued for upload');
  });
}
