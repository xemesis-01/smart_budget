import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/core/database/services/debt_loan_service.dart';
import 'package:smart_budget/core/database/services/wallet_service.dart';

void main() {
  late AppDatabase database;
  late DebtLoanService debtLoanService;
  late WalletService walletService;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    debtLoanService = DebtLoanService(database);
    walletService = WalletService(database);
  });

  tearDown(() async {
    await database.close();
  });

  Future<int> walletBalance(int walletId) async {
    final wallets = await walletService.watchWalletsWithBalances().first;
    return wallets.singleWhere((wallet) => wallet.id == walletId).balance;
  }

  test('un remboursement partiel diminue le portefeuille et le solde dû', () async {
    final walletId = await walletService.createWallet(
      name: 'Espèces',
      type: 'cash',
      initialBalance: 100000,
    );
    final dossierId = await debtLoanService.createDossier(
      personName: 'Amadou',
      type: 'debt',
      initialAmount: 100000,
    );

    await debtLoanService.addRepayment(
      dossierId: dossierId,
      amount: 30000,
      walletId: walletId,
    );

    final dossier = (await debtLoanService.getDossiers()).single;
    expect(dossier.remainingAmount, 70000);
    expect(dossier.repaidAmount, 30000);
    expect(await walletBalance(walletId), 70000);
  });

  test('annuler un remboursement restaure le portefeuille et le montant dû', () async {
    final walletId = await walletService.createWallet(
      name: 'Espèces',
      type: 'cash',
      initialBalance: 100000,
    );
    final dossierId = await debtLoanService.createDossier(
      personName: 'Amadou',
      type: 'debt',
      initialAmount: 100000,
    );

    await debtLoanService.addRepayment(
      dossierId: dossierId,
      amount: 30000,
      walletId: walletId,
    );
    final repayment = (await debtLoanService.getRepayments(dossierId)).single;

    await debtLoanService.cancelRepayment(repayment.id);

    final dossier = (await debtLoanService.getDossiers()).single;
    final history = (await debtLoanService.getRepayments(dossierId)).single;
    expect(dossier.remainingAmount, 100000);
    expect(history.status, 'cancelled');
    expect(history.cancellationTransactionId, isNotNull);
    expect(await walletBalance(walletId), 100000);
  });

  test('supprimer le dossier conserve les mouvements du portefeuille', () async {
    final walletId = await walletService.createWallet(
      name: 'Espèces',
      type: 'cash',
      initialBalance: 100000,
    );
    final dossierId = await debtLoanService.createDossier(
      personName: 'Amadou',
      type: 'debt',
      initialAmount: 100000,
    );

    await debtLoanService.addRepayment(
      dossierId: dossierId,
      amount: 30000,
      walletId: walletId,
    );

    await debtLoanService.deleteDossier(dossierId);

    expect(await debtLoanService.getDossiers(), isEmpty);
    expect(await database.select(database.debtLoanRepayments).get(), isEmpty);

    final movements = await database.select(database.transactions).get();
    expect(movements, hasLength(2));
    expect(movements.last.description, 'Remboursement de dette · dossier supprimé');
    expect(await walletBalance(walletId), 70000);
  });

  test('un remboursement sans portefeuille modifie uniquement le dossier', () async {
    final dossierId = await debtLoanService.createDossier(
      personName: 'Aïssata',
      type: 'loan',
      initialAmount: 50000,
    );

    await debtLoanService.addRepayment(
      dossierId: dossierId,
      amount: 15000,
    );

    final dossier = (await debtLoanService.getDossiers()).single;
    expect(dossier.remainingAmount, 35000);
    expect(dossier.repaidAmount, 15000);
    expect(await database.select(database.transactions).get(), isEmpty);
  });

  test('abandonner le solde archive le dossier sans toucher au portefeuille', () async {
    final walletId = await walletService.createWallet(
      name: 'Espèces',
      type: 'cash',
      initialBalance: 100000,
    );
    final dossierId = await debtLoanService.createDossier(
      personName: 'Amadou',
      type: 'debt',
      initialAmount: 50000,
    );
    await debtLoanService.addRepayment(
      dossierId: dossierId,
      amount: 20000,
      walletId: walletId,
    );

    await expectLater(
      debtLoanService.abandonRemaining(dossierId: dossierId, reason: ' '),
      throwsArgumentError,
    );
    await debtLoanService.abandonRemaining(
      dossierId: dossierId,
      reason: 'Accord amiable',
    );

    final dossier = (await debtLoanService.getDossiers()).single;
    expect(dossier.status, 'abandoned');
    expect(dossier.remainingAmount, 0);
    expect(dossier.abandonedAmount, 30000);
    expect(dossier.abandonmentReason, 'Accord amiable');
    expect(await walletBalance(walletId), 80000);
  });

  test('la modification respecte les remboursements enregistrés', () async {
    final dossierId = await debtLoanService.createDossier(
      personName: 'Amadou',
      type: 'debt',
      initialAmount: 50000,
      dueDate: DateTime(2030),
    );
    Future<void> update({String type = 'debt', required int amount}) =>
        debtLoanService.updateDossier(
          id: dossierId,
          personName: 'Amadou Traoré',
          type: type,
          initialAmount: amount,
        );

    await update(type: 'loan', amount: 50000);
    await update(amount: 50000);
    await debtLoanService.addRepayment(dossierId: dossierId, amount: 20000);

    await expectLater(update(amount: 19999), throwsStateError);
    await expectLater(update(type: 'loan', amount: 50000), throwsStateError);

    await update(amount: 20000);
    final dossier = (await debtLoanService.getDossiers()).single;
    expect(dossier.personName, 'Amadou Traoré');
    expect(dossier.dueDate, isNull);
    expect(dossier.status, 'completed');
  });
}
