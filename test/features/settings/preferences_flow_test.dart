import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_budget/app/theme/app_theme.dart';
import 'package:smart_budget/core/preferences/app_preferences.dart';
import 'package:smart_budget/features/settings/presentation/preferences_screen.dart';
import 'package:smart_budget/features/settings/presentation/security_screen.dart';

import '../../support/flow_helpers.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    AppPreferencesStore.notifier.value = const AppPreferences();
  });

  Widget app(Widget home) => ValueListenableBuilder<AppPreferences>(
        valueListenable: AppPreferencesStore.notifier,
        builder: (_, preferences, _) => MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: preferences.themeMode,
          home: home,
        ),
      );

  /// Forgets the values in memory, as when the app restarts.
  Future<AppPreferences> reload() async {
    AppPreferencesStore.notifier.value = const AppPreferences();
    await AppPreferencesStore.load();
    return AppPreferencesStore.current;
  }

  testWidgets('le thème et les notifications sont conservés', (tester) async {
    await tester.pumpWidget(app(const PreferencesScreen()));
    await tapOn(tester, find.text('Système'));
    await tapOn(tester, find.text('Sombre').last);
    await tester.pumpAndSettle();
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, const Color(0xFF0F172A));

    await tapOn(tester, find.byType(Switch).at(2));
    await tester.pumpAndSettle();

    final stored = await reload();
    expect(stored.themeMode, ThemeMode.dark);
    expect(stored.debtReminders, isFalse);
    expect(stored.showBudgetAlerts, isTrue);
  });

  testWidgets('le délai est conservé et la biométrie masquée', (tester) async {
    await tester.pumpWidget(app(const SecurityScreen()));
    expect(find.text('Biométrie'), findsNothing);
    await tapOn(tester, find.text('1 min'));
    await tapOn(tester, find.text('5 min').last);
    await tester.pumpAndSettle();
    expect((await reload()).lockDelay, LockDelay.fiveMinutes);
  });

  test('des valeurs inconnues donnent les réglages par défaut', () {
    final preferences =
        AppPreferences.fromJson({'themeMode': 'x', 'lockDelay': 3});
    expect(preferences.toJson(), const AppPreferences().toJson());
  });
}
