import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/core/database/services/category_limit_service.dart';
import 'package:smart_budget/core/database/services/monthly_budget_service.dart';
import 'package:smart_budget/core/database/services/transaction_service.dart';
import 'package:smart_budget/core/database/services/wallet_service.dart';
import 'package:smart_budget/core/notifications/budget_alert_service.dart';

void main() {
  test('alerte une seule fois, au moment du dépassement', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final now = DateTime(2026, 3, 15);
    final walletId = await WalletService(database)
        .createWallet(name: 'Caisse', type: 'Espèces', initialBalance: 90000);
    final category =
        (await database.select(database.expenseCategories).get()).first;
    await CategoryLimitService(database).setLimit(category.id, 1000);
    await MonthlyBudgetService(database).saveBudget(1500, now: now);

    Future<List<String>> spend(int amount, {DateTime? date}) async {
      await TransactionService(database).addExpense(
        walletId: walletId,
        amount: amount,
        category: category.name,
        date: date ?? now,
      );
      final alerts = await BudgetAlertService(database).alertsFor(
        amount: amount,
        category: category.name,
        date: date ?? now,
        now: now,
      );
      return alerts.map((alert) => alert.title).toList();
    }

    expect(await spend(1000), isEmpty, reason: 'plafond atteint, pas dépassé');
    expect(await spend(100), ['Plafond dépassé']);
    expect(await spend(500), ['Budget mensuel dépassé']);
    expect(await spend(500), isEmpty, reason: 'déjà signalé');
    expect(await spend(5000, date: DateTime(2026, 2, 3)), isEmpty);
  });
}
