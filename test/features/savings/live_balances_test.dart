import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/core/database/services/savings_service.dart';
import 'package:smart_budget/core/database/services/transaction_service.dart';
import 'package:smart_budget/core/database/services/wallet_service.dart';
import 'package:smart_budget/features/savings/savings_screen.dart';

import '../../support/flow_helpers.dart';

/// The Épargne tab stays alive while money moves in the other tabs.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;

  setUpAll(() => directory = useTemporaryDatabase());
  tearDownAll(() async {
    await appDatabase.close();
    directory.deleteSync(recursive: true);
  });

  testWidgets('un revenu et un portefeuille ajoutés ailleurs sont pris en compte',
      (tester) async {
    final wallets = WalletService(appDatabase);
    final savings = SavingsService(appDatabase);
    final walletId = await tester.runAsync(() async {
      await savings.createGoal(name: 'Moto', targetAmount: 9000);
      return wallets.createWallet(
        name: 'Espèces',
        type: 'Espèces',
        initialBalance: 0,
      );
    });
    await tester.pumpWidget(const MaterialApp(home: SavingsScreen()));
    await waitFor(tester, find.text('Moto'));
    await settleDatabase(tester);

    await tester.runAsync(() async {
      await TransactionService(appDatabase).addIncome(
        walletId: walletId!,
        amount: 5000,
        description: '',
        date: DateTime.now(),
      );
      await wallets.createWallet(
        name: 'Banque',
        type: 'Banque',
        initialBalance: 200,
      );
    });
    await settleDatabase(tester);

    await tapOn(tester, find.text('Ajouter'));
    await tester.enterText(find.byType(TextField).first, '3000');
    await tapOn(tester, find.byType(CheckboxListTile));
    await tapOn(tester, find.text('Portefeuille'));
    expect(find.text('Banque — 200 FCFA'), findsWidgets);
    await tapOn(tester, find.text('Espèces — 5 000 FCFA').last);
    await tapOn(tester, find.text('Confirmer l’ajout'));
    await waitFor(tester, find.text('Ajout enregistré.'));

    expect(await tester.runAsync(savings.getTotalSaved), 3000);
    expect(await tester.runAsync(() => wallets.getBalance(walletId!)), 2000);
    await closeScreen(tester);
  });
}
