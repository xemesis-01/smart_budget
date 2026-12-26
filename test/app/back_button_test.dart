import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_budget/app/router/app_router.dart';
import 'package:smart_budget/app/theme/app_theme.dart';

import '../support/flow_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;

  setUpAll(() async {
    directory = useTemporaryDatabase();
    // The real font, so that texts have their real width.
    final inter = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-Bold.ttf'));
    await inter.load();
  });
  // The database is left open: queries started under the simulated clock of
  // the test never let it close.
  tearDownAll(() => directory.deleteSync(recursive: true));

  testWidgets('retour : sous-page, puis onglet, puis Accueil, puis sortie',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    addTearDown(tester.view.reset);
    var exits = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      },
    );

    int tab() =>
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;
    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await settleDatabase(tester);
    }

    await tester.pumpWidget(MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: appRouter,
    ));
    await waitFor(tester, find.byType(NavigationBar));

    for (final (index, label) in [
      (1, 'Activités'),
      (2, 'Statistiques'),
      (3, 'Épargne'),
      (4, 'Paramètres'),
    ]) {
      await tapOn(
        tester,
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
      );
      expect(tab(), index);
      if (index == 4) {
        await tapOn(tester, find.text('Sécurité'));
        await settleDatabase(tester);
        expect(find.text('Code PIN'), findsOneWidget);
        await back();
        expect(find.text('Code PIN'), findsNothing);
        expect(tab(), 4);
      }
      await back();
      expect(tab(), 0, reason: label);
      expect(exits, 0, reason: label);
    }

    // Une page ouverte par-dessus les onglets se ferme sans quitter.
    appRouter.push('/debts-loans');
    await settleDatabase(tester);
    expect(find.text('À rembourser'), findsWidgets);
    await back();
    expect(tab(), 0);
    expect(exits, 0);

    await back();
    expect(exits, 1);

    await tester.pumpWidget(const SizedBox());
    await settleDatabase(tester);
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });
}
