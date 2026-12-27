import '../database/app_database.dart';
import '../database/services/category_limit_service.dart';
import '../database/services/monthly_budget_service.dart';
import '../preferences/app_preferences.dart';
import 'debt_loan_notification_service.dart';

class BudgetAlert {
  final int id;
  final String title;
  final String body;

  const BudgetAlert(this.id, this.title, this.body);
}

/// Alerts once, when an expense makes the month go over its budget or over
/// the limit of its category.
class BudgetAlertService {
  final AppDatabase database;

  BudgetAlertService(this.database);

  Future<void> notifyAfterExpense({
    required int amount,
    required String category,
    required DateTime date,
  }) async {
    if (!AppPreferencesStore.current.showBudgetAlerts) return;
    try {
      final alerts =
          await alertsFor(amount: amount, category: category, date: date);
      for (final alert in alerts) {
        await DebtLoanNotificationService.instance.showBudgetAlert(
          id: alert.id,
          title: alert.title,
          body: alert.body,
        );
      }
    } catch (_) {
      // The expense is already saved: a failed alert must not report an error.
    }
  }

  /// Alerts caused by an expense of [amount] that is already recorded.
  /// No amount in the text: it can be visible on the phone's lock screen.
  Future<List<BudgetAlert>> alertsFor({
    required int amount,
    required String category,
    required DateTime date,
    DateTime? now,
  }) async {
    final current = now ?? DateTime.now();
    if (date.year != current.year || date.month != current.month) return [];

    final summary =
        await MonthlyBudgetService(database).loadSummary(now: current);
    final status = await CategoryLimitService(database)
        .watchStatus(category, current)
        .first;

    // Identifiers ending in 1 to 3 belong to the debt and loan reminders.
    return [
      if (summary.budget > 0 &&
          summary.exceeded > 0 &&
          summary.spent - amount <= summary.budget)
        const BudgetAlert(
          4,
          'Budget mensuel dépassé',
          'Tes dépenses du mois dépassent le budget prévu.',
        ),
      if (status != null &&
          status.exceeded > 0 &&
          status.exceededWith(-amount) == 0)
        BudgetAlert(
          status.categoryId * 10 + 5,
          'Plafond dépassé',
          'Le plafond du mois pour « $category » est dépassé.',
        ),
    ];
  }
}
