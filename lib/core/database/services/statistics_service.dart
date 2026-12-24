import 'package:drift/drift.dart';

import '../app_database.dart';

class CategoryExpenseTotal {
  final String category;
  final int amount;

  const CategoryExpenseTotal({
    required this.category,
    required this.amount,
  });
}

class StatisticsSummary {
  final int income;
  final int expenses;
  final List<CategoryExpenseTotal> expensesByCategory;

  const StatisticsSummary({
    required this.income,
    required this.expenses,
    required this.expensesByCategory,
  });

  int get balance => income - expenses;
}

class PeriodComparisonPoint {
  final String label;
  final int income;
  final int expenses;

  const PeriodComparisonPoint({
    required this.label,
    required this.income,
    required this.expenses,
  });
}

class StatisticsService {
  final AppDatabase database;

  StatisticsService(this.database);

  /// Watches income and expense transactions in [start, end).
  ///
  /// The end date is exclusive. Only real income and expense operations are
  /// included; initial balances, savings transfers and debt/loan operations
  /// are intentionally excluded.
  Stream<StatisticsSummary> watchSummary({
    required DateTime start,
    required DateTime end,
  }) {
    if (!end.isAfter(start)) {
      throw ArgumentError('La date de fin doit être après la date de début.');
    }

    final query = database.select(database.transactions)
      ..where(
        (transaction) =>
            transaction.date.isBiggerOrEqualValue(start) &
            transaction.date.isSmallerThanValue(end) &
            (transaction.type.equals('income') |
                transaction.type.equals('expense')),
      );

    return query.watch().map((transactions) {
      var income = 0;
      var expenses = 0;
      final categoryTotals = <String, int>{};

      for (final transaction in transactions) {
        if (transaction.type == 'income') {
          income += transaction.amount;
        } else if (transaction.type == 'expense') {
          expenses += transaction.amount;
          final category = transaction.category?.trim();
          final categoryName =
              category == null || category.isEmpty
                  ? 'Non catégorisées'
                  : category;
          categoryTotals.update(
            categoryName,
            (total) => total + transaction.amount,
            ifAbsent: () => transaction.amount,
          );
        }
      }

      final categories = categoryTotals.entries
          .map(
            (entry) => CategoryExpenseTotal(
              category: entry.key,
              amount: entry.value,
            ),
          )
          .toList()
        ..sort((a, b) => b.amount.compareTo(a.amount));

      return StatisticsSummary(
        income: income,
        expenses: expenses,
        expensesByCategory: categories,
      );
    });
  }

  /// Compares income and expenses in daily or monthly buckets.
  /// Empty buckets are included so the chart keeps a consistent timeline.
  Stream<List<PeriodComparisonPoint>> watchComparison({
    required DateTime start,
    required DateTime end,
    required bool monthlyBuckets,
  }) {
    if (!end.isAfter(start)) {
      throw ArgumentError('La date de fin doit être après la date de début.');
    }

    final query = database.select(database.transactions)
      ..where(
        (transaction) =>
            transaction.date.isBiggerOrEqualValue(start) &
            transaction.date.isSmallerThanValue(end) &
            (transaction.type.equals('income') |
                transaction.type.equals('expense')),
      );

    return query.watch().map((transactions) {
      final buckets = <DateTime, List<int>>{};
      var cursor = monthlyBuckets
          ? DateTime(start.year, start.month)
          : DateTime(start.year, start.month, start.day);
      final limit = monthlyBuckets
          ? DateTime(end.year, end.month)
          : DateTime(end.year, end.month, end.day);

      while (cursor.isBefore(limit)) {
        buckets[cursor] = [0, 0];
        cursor = monthlyBuckets
            ? DateTime(cursor.year, cursor.month + 1)
            : cursor.add(const Duration(days: 1));
      }

      for (final transaction in transactions) {
        final date = transaction.date;
        final key = monthlyBuckets
            ? DateTime(date.year, date.month)
            : DateTime(date.year, date.month, date.day);
        final totals = buckets[key];
        if (totals == null) continue;
        if (transaction.type == 'income') {
          totals[0] += transaction.amount;
        } else if (transaction.type == 'expense') {
          totals[1] += transaction.amount;
        }
      }

      const months = [
        'Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin',
        'Juil', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc',
      ];
      return buckets.entries.map((entry) {
        final date = entry.key;
        final label = monthlyBuckets
            ? months[date.month - 1]
            : date.day.toString();
        return PeriodComparisonPoint(
          label: label,
          income: entry.value[0],
          expenses: entry.value[1],
        );
      }).toList();
    });
  }
}
