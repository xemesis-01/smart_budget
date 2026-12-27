import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/core/database/services/category_limit_service.dart';
import 'package:smart_budget/core/database/services/debt_loan_service.dart';
import 'package:smart_budget/core/database/services/financial_insight_service.dart';
import 'package:smart_budget/core/database/services/savings_service.dart';
import 'package:smart_budget/core/database/services/transaction_service.dart';
import 'package:smart_budget/core/database/services/wallet_service.dart';

void main() {
  late AppDatabase database;
  late int walletId;
  final now = DateTime(2026, 3, 10, 15);

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    walletId = await WalletService(database)
        .createWallet(name: 'Caisse', type: 'Espèces', initialBalance: 90000);
  });
  tearDown(() => database.close());

  Future<void> spend(int amount, DateTime date, [String category = 'Santé']) =>
      TransactionService(database).addExpense(
        walletId: walletId,
        amount: amount,
        category: category,
        date: date,
      );

  Future<void> earn(int amount, DateTime date) => TransactionService(database)
      .addIncome(walletId: walletId, amount: amount, date: date);

  Future<List<String>> march() async =>
      (await FinancialInsightService(database).computeInsights(
        start: DateTime(2026, 3),
        end: DateTime(2026, 4),
        previousStart: DateTime(2026, 2),
        now: now,
      ))
          .map((item) => item.text)
          .toList();

  test('aucun bilan sans revenu ni dépense, même avec un solde initial',
      () async {
    expect(await march(), isEmpty);
  });

  test('compare la même durée du mois précédent', () async {
    await earn(10000, DateTime(2026, 3, 2));
    await spend(3000, DateTime(2026, 3, 10, 9));
    await spend(2000, DateTime(2026, 2, 10, 20));
    await spend(50000, DateTime(2026, 2, 11));

    expect(await march(), [
      'Il vous reste 7 000 FCFA de vos revenus, soit 70 %.',
      'Vous avez dépensé 50 % de plus que sur la même durée de la période précédente (2 000 FCFA).',
    ]);
  });

  test('les alertes passent en premier', () async {
    await earn(1000, DateTime(2026, 3, 2));
    await spend(3000, DateTime(2026, 3, 3));
    await spend(1000, DateTime(2026, 3, 4), 'Transport');
    final health = (await database.select(database.expenseCategories).get())
        .firstWhere((item) => item.name == 'Santé');
    await CategoryLimitService(database).setLimit(health.id, 2000);
    await DebtLoanService(database).createDossier(
      personName: 'Amadou',
      type: 'debt',
      initialAmount: 800,
      dueDate: DateTime(2020),
    );

    expect(await march(), [
      'Vos dépenses dépassent vos revenus de 3 000 FCFA.',
      'Plafond du mois dépassé : Santé.',
      '800 FCFA de dettes ont dépassé leur échéance.',
      '« Santé » représente 75 % de vos dépenses.',
    ]);
  });

  test('le bilan se met à jour après une opération', () async {
    final today = DateTime.now();
    final stream = FinancialInsightService(database).watchInsights(
      start: DateTime(today.year, today.month),
      end: DateTime(today.year, today.month + 1),
      previousStart: DateTime(today.year, today.month - 1),
    );
    final expectation = expectLater(
      stream,
      emitsInOrder([isEmpty, emitsThrough(isNotEmpty)]),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await earn(500, today);
    await expectation;
  });

  test('les totaux des dettes et prêts suivent les remboursements', () async {
    final service = DebtLoanService(database);
    final debt = await service.createDossier(
        personName: 'A', type: 'debt', initialAmount: 5000);
    await service.createDossier(
        personName: 'B', type: 'loan', initialAmount: 700);
    await service.addRepayment(dossierId: debt, amount: 2000);
    var totals = await service.watchTotals().first;
    expect((totals.toRepay, totals.toReceive), (3000, 700));

    await service
        .cancelRepayment((await service.getRepayments(debt)).single.id);
    totals = await service.watchTotals().first;
    expect(totals.toRepay, 5000);
  });

  test('échéance d’un objectif : retard et effort mensuel', () async {
    final service = SavingsService(database);
    final id = await service.createGoal(
      name: 'Moto',
      targetAmount: 10000,
      deadline: DateTime(2026, 5, 10),
    );
    await service.deposit(goalId: id, amount: 1000);
    final goal = (await service.getGoals()).single;
    expect(goal.monthlyAmountNeeded(now: now), 3000);
    expect(goal.isLate(now: DateTime(2026, 5, 10, 23)), isFalse);
    expect(goal.isLate(now: DateTime(2026, 5, 11)), isTrue);
    expect(goal.monthlyAmountNeeded(now: DateTime(2026, 5, 11)), isNull);
  });

  test('l’historique d’un portefeuille ne montre que ses opérations', () async {
    final other = await WalletService(database)
        .createWallet(name: 'Banque', type: 'Banque', initialBalance: 100);
    await database.into(database.transactions).insert(
          TransactionsCompanion.insert(
            walletId: other,
            amount: 40,
            type: 'expense',
            date: Value(DateTime(2030)),
          ),
        );
    final items = await TransactionService(database)
        .watchWalletTransactions(other)
        .first;
    expect(items.map((item) => item.amount), [40, 100]);
  });
}
