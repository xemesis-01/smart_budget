import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/core/database/services/wallet_service.dart';
import 'package:smart_budget/features/activities/presentation/expense_form_screen.dart';
import 'package:smart_budget/features/settings/presentation/financial_management_screen.dart';

import '../../support/flow_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;

  setUpAll(() => directory = useTemporaryDatabase());

  tearDownAll(() async {
    await appDatabase.close();
    directory.deleteSync(recursive: true);
  });

  testWidgets('catégorie, plafond, avertissement et renouvellement',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 4200);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.runAsync(
      () => WalletService(appDatabase).createWallet(
        name: 'Espèces',
        type: 'Espèces',
        initialBalance: 5000,
      ),
    );
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const FinancialManagementScreen(),
      ),
      GoRoute(
        path: '/expense',
        builder: (_, _) => const ExpenseFormScreen(),
      ),
    ]);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    // Ajouter puis renommer une catégorie.
    await waitFor(tester, find.text('Catégories'));
    await tapOn(tester, find.text('Catégories'));
    await waitFor(tester, find.text('Transport'));
    await tapOn(tester, find.text('Nouvelle catégorie'));
    await tester.enterText(find.byType(TextField), 'Animau');
    await tapOn(tester, find.text('Ajouter'));
    await waitFor(tester, find.text('Animau'));
    await tapOn(tester, find.byTooltip('Actions pour Animau'));
    await tapOn(tester, find.text('Renommer'));
    await tester.enterText(find.byType(TextField), 'Animaux');
    await tapOn(tester, find.text('Enregistrer'));
    await waitFor(tester, find.text('Animaux'));

    // Une catégorie par défaut ne propose pas la suppression.
    await tapOn(tester, find.byTooltip('Actions pour Transport'));
    expect(find.text('Supprimer'), findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await waitFor(tester, find.text('Transport'));
    await tester.pageBack();

    // Définir un plafond.
    await waitFor(tester, find.text('Limites par catégorie'));
    await tapOn(tester, find.text('Limites par catégorie'));
    await waitFor(tester, find.text('Animaux'));
    await tapOn(tester, find.text('Animaux'));
    await tester.enterText(find.byType(TextField), '1000');
    await tapOn(tester, find.text('Enregistrer'));
    await waitFor(tester, find.text('Reste 1 000 FCFA'));
    await tester.pageBack();

    // Le formulaire avertit, mais enregistre la dépense.
    await waitFor(tester, find.text('Renouvellement du budget'));
    router.push('/expense');
    await waitFor(tester, find.text('Montant dépensé (FCFA)'));
    await tapOn(tester, find.byType(DropdownButtonFormField<String>));
    await tapOn(tester, find.text('Animaux').last);
    await waitFor(tester, find.textContaining('Reste 1 000 FCFA'));
    await tester.enterText(find.byType(TextFormField).first, '1200');
    await tester.pump();
    expect(find.textContaining('dépassé de 200 FCFA'), findsOneWidget);
    await tapOn(tester, find.text('Enregistrer la dépense'));
    await waitFor(
      tester,
      find.textContaining('Plafond « Animaux » dépassé de 200 FCFA'),
    );
    final saved = await tester.runAsync(
      () => (appDatabase.select(appDatabase.transactions)
            ..where((item) => item.type.equals('expense')))
          .getSingle(),
    );
    expect(saved!.amount, 1200);

    // Renouvellement.
    await waitFor(tester, find.text('Renouvellement du budget'));
    await tapOn(tester, find.text('Renouvellement du budget'));
    await waitFor(tester, find.text('Repartir à 0'));
    await tapOn(tester, find.text('Repartir à 0'));
    await waitFor(tester, find.text('Renouvellement enregistré.'));
  });
}
