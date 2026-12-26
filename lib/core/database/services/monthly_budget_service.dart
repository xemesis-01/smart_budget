import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../app_database.dart';

class MonthlyBudgetSummary {
  final int budget;
  final int spent;

  const MonthlyBudgetSummary({required this.budget, required this.spent});

  int get remaining => spent >= budget ? 0 : budget - spent;
  int get exceeded => spent > budget ? spent - budget : 0;
  double get progress => budget <= 0 ? 0 : (spent / budget).clamp(0.0, 1.0);
}

enum BudgetRenewalMode {
  /// The last defined budget applies to the following months.
  carryOver,

  /// Each month starts at 0 until a budget is defined.
  reset,
}

class MonthlyBudgetService {
  static const _renewalKey = 'budget_renewal_mode';

  final AppDatabase database;

  MonthlyBudgetService(this.database);

  static final ValueNotifier<MonthlyBudgetSummary> summaryNotifier =
      ValueNotifier(const MonthlyBudgetSummary(budget: 0, spent: 0));

  String _monthKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  Future<BudgetRenewalMode> getRenewalMode() async {
    final row = await (database.select(database.appSettings)
          ..where((setting) => setting.key.equals(_renewalKey)))
        .getSingleOrNull();
    return row?.value == BudgetRenewalMode.reset.name
        ? BudgetRenewalMode.reset
        : BudgetRenewalMode.carryOver;
  }

  /// Changes how the next months start. The current budget is kept.
  Future<void> setRenewalMode(BudgetRenewalMode mode, {DateTime? now}) async {
    await database.transaction(() async {
      // A carried over budget has no row of its own: store it first, or
      // switching to reset would also clear the current month.
      final current = await loadSummary(now: now);
      if (current.budget > 0) await saveBudget(current.budget, now: now);

      await database.into(database.appSettings).insertOnConflictUpdate(
            AppSettingsCompanion.insert(key: _renewalKey, value: mode.name),
          );
    });
    await loadSummary(now: now);
  }

  Future<MonthlyBudgetSummary> loadSummary({DateTime? now}) async {
    final current = now ?? DateTime.now();
    final start = DateTime(current.year, current.month);
    final next = DateTime(current.year, current.month + 1);
    final key = _monthKey(current);

    final budgetRows = await database.customSelect(
      'SELECT amount FROM monthly_budgets WHERE month_key = ?',
      variables: [Variable<String>(key)],
    ).get();

    int budget;
    if (budgetRows.isNotEmpty) {
      budget = budgetRows.first.read<int>('amount');
    } else if (await getRenewalMode() == BudgetRenewalMode.reset) {
      budget = 0;
    } else {
      final previousRows = await database.customSelect(
        'SELECT amount FROM monthly_budgets WHERE month_key < ? ORDER BY month_key DESC LIMIT 1',
        variables: [Variable<String>(key)],
      ).get();
      budget = previousRows.isEmpty ? 0 : previousRows.first.read<int>('amount');
    }

    final expenseRows = await database.customSelect(
      "SELECT COALESCE(SUM(amount), 0) AS total FROM transactions WHERE type = 'expense' AND date >= ? AND date < ?",
      variables: [Variable<DateTime>(start), Variable<DateTime>(next)],
      readsFrom: {database.transactions},
    ).get();

    final result = MonthlyBudgetSummary(
      budget: budget,
      spent: expenseRows.first.read<int>('total'),
    );
    summaryNotifier.value = result;
    return result;
  }

  Future<void> saveBudget(int amount, {DateTime? now}) async {
    if (amount < 0) {
      throw ArgumentError.value(amount, 'amount', 'Le budget ne peut pas être négatif.');
    }
    final key = _monthKey(now ?? DateTime.now());
    await database.customStatement(
      'INSERT INTO monthly_budgets (month_key, amount) VALUES (?, ?) '
      'ON CONFLICT(month_key) DO UPDATE SET amount = excluded.amount',
      [key, amount],
    );
    await loadSummary(now: now);
  }
}
