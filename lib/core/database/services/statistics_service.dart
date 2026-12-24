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
}
