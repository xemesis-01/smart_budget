import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/core/database/services/category_limit_service.dart';
import 'package:smart_budget/core/database/services/expense_category_service.dart';
import 'package:smart_budget/core/database/services/monthly_budget_service.dart';
import 'package:smart_budget/core/database/services/transaction_service.dart';
import 'package:smart_budget/core/database/services/wallet_service.dart';

void main() {
  late AppDatabase database;
  late ExpenseCategoryService categories;
  late CategoryLimitService limits;
  late MonthlyBudgetService budgets;
  late int walletId;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    categories = ExpenseCategoryService(database);
    limits = CategoryLimitService(database);
    budgets = MonthlyBudgetService(database);
    walletId = await WalletService(database)
        .createWallet(name: 'Espèces', type: 'Espèces', initialBalance: 0);
  });

  tearDown(() => database.close());

  Future<void> spend(int amount, String category, DateTime date) =>
      TransactionService(database).addExpense(
        walletId: walletId,
        amount: amount,
        category: category,
        date: date,
      );

  test('le plafond ne compte que les dépenses du mois', () async {
    final id = await categories.addCategory('Animaux');
    await limits.setLimit(id, 1000);
    await spend(900, 'Animaux', DateTime(2026, 11, 30, 23, 59));
    await spend(600, 'Animaux', DateTime(2026, 12));
    await spend(700, 'Animaux', DateTime(2026, 12, 31, 23, 59));
    await spend(50, 'Transport', DateTime(2026, 12, 5));
    await spend(800, 'Animaux', DateTime(2027));

    final status =
        (await limits.watchStatus('Animaux', DateTime(2026, 12, 15)).first)!;
    expect(status.spent, 1300);
    expect(status.exceeded, 300);
    expect(status.remaining, 0);

    final november =
        (await limits.watchStatus('Animaux', DateTime(2026, 11)).first)!;
    expect(november.remaining, 100);
    expect(november.exceededWith(100), 0);
    expect(november.exceededWith(101), 1);
  });

  test('un plafond se retire et refuse zéro', () async {
    final id = await categories.addCategory('Animaux');
    await expectLater(limits.setLimit(id, 0), throwsArgumentError);
    await limits.setLimit(id, 1000);
    await limits.setLimit(id, null);
    final status = await limits.watchStatus('Animaux', DateTime(2026)).first;
    expect(status!.limit, isNull);
    expect(status.exceeded, 0);
  });

  test('renommer suit les dépenses et garde le plafond', () async {
    final id = await categories.addCategory('Animaux');
    await limits.setLimit(id, 1000);
    await spend(600, 'Animaux', DateTime(2026, 12, 2));

    await categories.renameCategory(id, '  Mes   animaux ');

    final status =
        await limits.watchStatus('Mes animaux', DateTime(2026, 12)).first;
    expect(status!.limit, 1000);
    expect(status.spent, 600);

    await expectLater(
      categories.renameCategory(id, 'transport'),
      throwsStateError,
    );
    // Seule la casse change : ce n'est pas un doublon.
    await categories.renameCategory(id, 'MES ANIMAUX');
  });

  test('une catégorie par défaut ne peut pas être supprimée', () async {
    final all = await database.select(database.expenseCategories).get();
    final transport = all.singleWhere((item) => item.name == 'Transport');
    await expectLater(
      categories.deleteCategory(transport.id),
      throwsStateError,
    );
  });

  group('Renouvellement', () {
    final november = DateTime(2026, 11, 10);
    final december = DateTime(2026, 12, 10);
    final january = DateTime(2027, 1, 10);

    Future<int> budget(DateTime now) async =>
        (await budgets.loadSummary(now: now)).budget;

    test('le montant est reconduit par défaut', () async {
      await budgets.saveBudget(50000, now: november);
      expect(await budgets.getRenewalMode(), BudgetRenewalMode.carryOver);
      expect(await budget(january), 50000);
    });

    test('repartir à 0 conserve le mois en cours', () async {
      await budgets.saveBudget(50000, now: november);

      await budgets.setRenewalMode(BudgetRenewalMode.reset, now: december);

      expect(await budget(december), 50000);
      expect(await budget(january), 0);

      await budgets.setRenewalMode(BudgetRenewalMode.carryOver, now: december);
      expect(await budget(january), 50000);
    });
  });
}
