import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/core/database/services/debt_loan_service.dart';
import 'package:smart_budget/core/database/services/savings_service.dart';
import 'package:smart_budget/features/debts_loans/debt_loans_screen.dart';
import 'package:smart_budget/features/savings/savings_screen.dart';

import '../../support/flow_helpers.dart';

/// Cancelling after typing an amount used to break the closing dialog.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;

  setUpAll(() => directory = useTemporaryDatabase());
  tearDownAll(() async {
    await appDatabase.close();
    directory.deleteSync(recursive: true);
  });

  testWidgets('annuler un ajout d’épargne après avoir saisi un montant',
      (tester) async {
    await tester.runAsync(() => SavingsService(appDatabase)
        .createGoal(name: 'Moto', targetAmount: 5000));
    await tester.pumpWidget(const MaterialApp(home: SavingsScreen()));
    await waitFor(tester, find.text('Moto'));

    await tapOn(tester, find.text('Ajouter'));
    await tester.enterText(find.byType(TextField).first, '500');
    await tapOn(tester, find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('0 % atteint'), findsOneWidget);
    await closeScreen(tester);
  });

  testWidgets('annuler un remboursement après avoir saisi un montant',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 3000);
    addTearDown(tester.view.reset);
    await tester.runAsync(() => DebtLoanService(appDatabase).createDossier(
          personName: 'Moussa',
          type: 'debt',
          initialAmount: 700,
        ));
    await tester.pumpWidget(const MaterialApp(home: DebtLoansScreen()));
    await waitFor(tester, find.text('Moussa'));
    await tapOn(tester, find.text('Moussa'));
    await waitFor(tester, find.text('Enregistrer un remboursement'));

    await tapOn(tester, find.text('Enregistrer un remboursement'));
    await tester.enterText(find.byType(TextField).first, '9 000');
    await tapOn(tester, find.text('Enregistrer'));
    expect(find.text('Le montant dépasse le solde restant.'), findsOneWidget);
    await tapOn(tester, find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
