import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/core/database/services/wallet_service.dart';
import 'package:smart_budget/features/activities/expense_form_screen.dart';
import 'package:smart_budget/features/activities/income_form_screen.dart';
import 'package:smart_budget/features/debts_loans/debt_loan_form_screen.dart';

import '../../support/flow_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;

  setUpAll(() async {
    directory = useTemporaryDatabase();
    await WalletService(appDatabase).createWallet(
      name: 'Espèces',
      type: 'Espèces',
      initialBalance: 5000,
    );
  });

  tearDownAll(() async {
    await appDatabase.close();
    directory.deleteSync(recursive: true);
  });

  Future<void> open(WidgetTester tester, Widget form) async {
    tester.view.physicalSize = const Size(1200, 4200);
    addTearDown(tester.view.resetPhysicalSize);
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const Text('Accueil')),
      GoRoute(path: '/form', builder: (_, _) => form),
    ]);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    router.push('/form');
    await waitFor(tester, find.byType(TextFormField));
  }

  Future<List<Transaction>> operations(WidgetTester tester, String type) async {
    final rows = await tester.runAsync(
      () => (appDatabase.select(appDatabase.transactions)
            ..where((item) => item.type.equals(type)))
          .get(),
    );
    return rows!;
  }

  testWidgets('une catégorie créée depuis le formulaire est utilisée',
      (tester) async {
    await open(tester, const ExpenseFormScreen());
    await tapOn(tester, find.text('Créer une catégorie'));
    await tester.enterText(find.byType(TextField).last, 'Cadeaux');
    await tapOn(tester, find.text('Ajouter'));
    await waitFor(tester, find.text('Catégorie ajoutée avec succès.'));
    await settleDatabase(tester);

    await tester.enterText(find.byType(TextFormField).first, '1 500');
    await tapOn(tester, find.text('Enregistrer la dépense'));
    await waitFor(tester, find.text('Accueil'));

    final expense = (await operations(tester, 'expense')).single;
    expect(expense.category, 'Cadeaux');
    expect(expense.amount, 1500);
    await closeScreen(tester);
  });

  for (final amount in ['1000.50', '1000,50', '-500']) {
    testWidgets('le montant « $amount » est refusé, pas transformé',
        (tester) async {
      await open(tester, const ExpenseFormScreen());
      final before = (await operations(tester, 'expense')).length;
      await tester.enterText(find.byType(TextFormField).first, amount);
      await tapOn(tester, find.text('Enregistrer la dépense'));
      await settleDatabase(tester);
      expect(await operations(tester, 'expense'), hasLength(before));

      await open(tester, const IncomeFormScreen());
      await tester.enterText(find.byType(TextFormField).first, amount);
      await tapOn(tester, find.byType(FilledButton));
      await settleDatabase(tester);
      expect(await operations(tester, 'income'), isEmpty);

      await open(tester, const DebtLoanFormScreen(initialType: 'debt'));
      await tester.enterText(find.byType(TextFormField).first, 'Moussa');
      await tester.enterText(find.byType(TextFormField).at(1), amount);
      await tapOn(tester, find.byType(FilledButton));
      await settleDatabase(tester);
      final dossiers = await tester.runAsync(
        () => appDatabase.select(appDatabase.debtsLoans).get(),
      );
      expect(dossiers, isEmpty);
      await closeScreen(tester);
    });
  }
}
