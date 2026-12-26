import 'package:drift/drift.dart';

import '../app_database.dart';

class CategoryLimitStatus {
  final int categoryId;
  final String name;

  /// Monthly limit, or null when the category has none.
  final int? limit;

  /// Expenses of the month, whichever wallet was used.
  final int spent;

  const CategoryLimitStatus({
    required this.categoryId,
    required this.name,
    required this.limit,
    required this.spent,
  });

  int get remaining => limit == null || spent >= limit! ? 0 : limit! - spent;
  int get exceeded => exceededWith(0);
  double get progress =>
      limit == null ? 0 : (spent / limit!).clamp(0.0, 1.0).toDouble();

  /// Amount over the limit once [extra] has also been spent.
  int exceededWith(int extra) =>
      limit == null || spent + extra <= limit! ? 0 : spent + extra - limit!;
}

class CategoryLimitService {
  final AppDatabase database;

  CategoryLimitService(this.database);

  /// Watches every category with its spending for the month of [month].
  /// Categories with a limit come first.
  Stream<List<CategoryLimitStatus>> watchStatuses(DateTime month) {
    return database.customSelect(
      '''
      SELECT c.id, c.name, c.monthly_limit,
        COALESCE(SUM(t.amount), 0) AS spent
      FROM expense_categories c
      LEFT JOIN transactions t ON t.category = c.name
        AND t.type = 'expense' AND t.date >= ? AND t.date < ?
      GROUP BY c.id
      ORDER BY c.monthly_limit IS NULL, c.name
      ''',
      variables: [
        Variable<DateTime>(DateTime(month.year, month.month)),
        Variable<DateTime>(DateTime(month.year, month.month + 1)),
      ],
      readsFrom: {database.expenseCategories, database.transactions},
    ).watch().map((rows) => rows
        .map((row) => CategoryLimitStatus(
              categoryId: row.read<int>('id'),
              name: row.read<String>('name'),
              limit: row.readNullable<int>('monthly_limit'),
              spent: row.read<int>('spent'),
            ))
        .toList());
  }

  /// Watches one category by name; null when it no longer exists.
  Stream<CategoryLimitStatus?> watchStatus(String name, DateTime month) =>
      watchStatuses(month).map(
        (items) => items.where((item) => item.name == name).firstOrNull,
      );

  /// Sets the monthly limit, or removes it when [limit] is null.
  Future<void> setLimit(int categoryId, int? limit) async {
    if (limit != null && limit <= 0) {
      throw ArgumentError.value(limit, 'limit', 'Le plafond doit être positif.');
    }
    final updated = await (database.update(database.expenseCategories)
          ..where((item) => item.id.equals(categoryId)))
        .write(ExpenseCategoriesCompanion(monthlyLimit: Value(limit)));
    if (updated == 0) throw StateError('Catégorie introuvable.');
  }
}
