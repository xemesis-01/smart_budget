import '../../utils/money_format.dart';
import '../app_database.dart';
import 'category_limit_service.dart';
import 'debt_loan_service.dart';
import 'savings_service.dart';
import 'statistics_service.dart';

class FinancialInsight {
  final String text;
  final bool isWarning;

  const FinancialInsight(this.text, {this.isWarning = false});
}

/// Short remarks on a period, computed on the device with simple rules from
/// the recorded operations. Warnings come first.
class FinancialInsightService {
  static const maxInsights = 4;

  final AppDatabase database;

  FinancialInsightService(this.database);

  Stream<List<FinancialInsight>> watchInsights({
    required DateTime start,
    required DateTime end,
    required DateTime previousStart,
  }) {
    return database.customSelect(
      'SELECT 1',
      readsFrom: {
        database.transactions,
        database.expenseCategories,
        database.savingsGoals,
        database.savingsTransactions,
        database.debtsLoans,
        database.debtLoanRepayments,
      },
    ).watch().asyncMap((_) => computeInsights(
          start: start,
          end: end,
          previousStart: previousStart,
        ));
  }

  /// Empty when the period [start, end) has no income and no expense.
  Future<List<FinancialInsight>> computeInsights({
    required DateTime start,
    required DateTime end,
    required DateTime previousStart,
    DateTime? now,
  }) async {
    final today = now ?? DateTime.now();
    final statistics = StatisticsService(database);
    final summary =
        await statistics.watchSummary(start: start, end: end).first;
    if (summary.income == 0 && summary.expenses == 0) return const [];

    final warnings = <FinancialInsight>[];
    final remarks = <FinancialInsight>[];
    void warn(String text) =>
        warnings.add(FinancialInsight(text, isWarning: true));

    if (summary.income == 0) {
      remarks.add(FinancialInsight(
        'Aucun revenu enregistré sur cette période, pour '
        '${formatFcfa(summary.expenses)} de dépenses.',
      ));
    } else if (summary.balance < 0) {
      warn('Vos dépenses dépassent vos revenus de '
          '${formatFcfa(-summary.balance)}.');
    } else {
      final kept = summary.balance * 100 ~/ summary.income;
      remarks.add(FinancialInsight(
        'Il vous reste ${formatFcfa(summary.balance)} de vos revenus, '
        'soit $kept %.',
      ));
    }

    final isCurrent = !today.isBefore(start) && today.isBefore(end);
    if (isCurrent) {
      final limits = await CategoryLimitService(database)
          .watchStatuses(today)
          .first;
      final exceeded = limits.where((item) => item.exceeded > 0);
      if (exceeded.isNotEmpty) {
        warn('Plafond du mois dépassé : '
            '${exceeded.map((item) => item.name).join(', ')}.');
      }

      final overdue = (await DebtLoanService(database).getDossiers())
          .where((item) => item.type == 'debt' && item.isOverdue)
          .fold<int>(0, (sum, item) => sum + item.remainingAmount);
      if (overdue > 0) {
        warn('${formatFcfa(overdue)} de dettes ont dépassé leur échéance.');
      }

      final late = (await SavingsService(database).getGoals())
          .where((goal) => goal.isLate(now: today));
      if (late.isNotEmpty) {
        warn('Objectif d’épargne en retard : '
            '${late.map((goal) => goal.name).join(', ')}.');
      }
    }

    // A running period is compared with the same number of days before.
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final elapsedEnd = isCurrent && tomorrow.isBefore(end) ? tomorrow : end;
    final days = _daysBetween(start, elapsedEnd);
    var previousEnd = DateTime(
      previousStart.year,
      previousStart.month,
      previousStart.day + days,
    );
    if (previousEnd.isAfter(start) || elapsedEnd == end) previousEnd = start;
    final previous = await statistics
        .watchSummary(start: previousStart, end: previousEnd)
        .first;
    if (previous.expenses > 0 && summary.expenses > 0) {
      final current = elapsedEnd == end
          ? summary.expenses
          : (await statistics
                  .watchSummary(start: start, end: elapsedEnd)
                  .first)
              .expenses;
      final change =
          ((current - previous.expenses) * 100 / previous.expenses).round();
      if (change.abs() >= 10) {
        remarks.add(FinancialInsight(
          'Vous avez dépensé ${change.abs()} % de '
          '${change > 0 ? 'plus' : 'moins'} que sur la même durée de la '
          'période précédente (${formatFcfa(previous.expenses)}).',
        ));
      }
    }

    if (summary.expensesByCategory.length > 1) {
      final top = summary.expensesByCategory.first;
      final share = (top.amount * 100 / summary.expenses).round();
      if (share >= 40) {
        remarks.add(FinancialInsight(
          '« ${top.category} » représente $share % de vos dépenses.',
        ));
      }
    }

    return [...warnings, ...remarks].take(maxInsights).toList();
  }

  static int _daysBetween(DateTime start, DateTime end) =>
      DateTime.utc(end.year, end.month, end.day)
          .difference(DateTime.utc(start.year, start.month, start.day))
          .inDays;
}
