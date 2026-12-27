import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/core/preferences/app_preferences.dart';
import 'package:smart_budget/features/security/app_lock_gate.dart';
import 'package:smart_budget/features/security/pin_service.dart';

import '../../support/fast_cryptography.dart';
import '../../support/flow_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  final lockScreen = find.text('Saisissez votre code PIN pour continuer');

  setUpAll(() async {
    Cryptography.instance = FastCryptography();
    directory = useTemporaryDatabase();
    FlutterSecureStorage.setMockInitialValues({});
    await PinService().savePin('1234');
  });

  tearDownAll(() async {
    await appDatabase.close();
    directory.deleteSync(recursive: true);
  });

  Future<void> unlock(WidgetTester tester) async {
    await waitFor(tester, lockScreen);
    for (final digit in ['1', '2', '3', '4']) {
      await tapOn(tester, find.text(digit));
    }
    await waitFor(tester, find.text('Contenu'));
  }

  Future<void> start(WidgetTester tester, LockDelay delay) async {
    AppPreferencesStore.notifier.value = AppPreferences(lockDelay: delay);
    // A router, as in the app: it decides who receives "back" first.
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(
          body: Column(children: [Text('Contenu'), TextField()]),
        ),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(
      builder: (_, child) => AppLockGate(child: child!),
      routerConfig: router,
    ));
    await waitFor(tester, lockScreen);
    expect(find.text('Contenu', skipOffstage: false), findsNothing);
    await unlock(tester);
  }

  Future<void> leaveAndReturn(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
  }

  testWidgets('immédiat : verrouille à la sortie et garde la saisie',
      (tester) async {
    await start(tester, LockDelay.immediate);
    await tester.pump(const Duration(seconds: 30));
    expect(lockScreen, findsNothing);
    await tester.enterText(find.byType(TextField), 'en cours');

    await leaveAndReturn(tester);
    expect(lockScreen, findsOneWidget);
    expect(find.text('en cours'), findsNothing);

    await unlock(tester);
    expect(find.text('en cours'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('le retour ne ferme pas une page cachée par le verrou',
      (tester) async {
    await start(tester, LockDelay.immediate);
    tester.state<NavigatorState>(find.byType(Navigator)).push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Formulaire')),
          ),
        );
    await tester.pumpAndSettle();
    await leaveAndReturn(tester);

    final exits = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        exits.add(call.method);
        return null;
      },
    );
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(exits, contains('SystemNavigator.pop'));
    expect(find.text('Formulaire', skipOffstage: false), findsOneWidget);
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('le délai choisi s’applique sans utilisation', (tester) async {
    await start(tester, LockDelay.thirtySeconds);
    await leaveAndReturn(tester);
    expect(lockScreen, findsNothing, reason: 'sortie plus courte que 30 s');
    await tester.pump(const Duration(seconds: 31));
    expect(lockScreen, findsOneWidget);

    // Un nouveau délai compte dès qu'il est choisi.
    await unlock(tester);
    AppPreferencesStore.notifier.value =
        const AppPreferences(lockDelay: LockDelay.fiveMinutes);
    await tester.pump(const Duration(minutes: 4));
    expect(lockScreen, findsNothing);
    await tester.pump(const Duration(minutes: 1, seconds: 1));
    expect(lockScreen, findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
