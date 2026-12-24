import 'package:drift/drift.dart';

import '../app_database.dart';

class ExpenseCategoryUsage {
  final ExpenseCategory category;
  final int usageCount;

  const ExpenseCategoryUsage({
    required this.category,
    required this.usageCount,
  });
}

class ExpenseCategoryService {
  final AppDatabase database;

  ExpenseCategoryService(this.database);

  /// Watches all categories, putting the most frequently used first.
  /// Categories with the same usage count are sorted alphabetically.
  Stream<List<ExpenseCategoryUsage>> watchCategoriesByUsage() {
    final usageCount = database.transactions.id.count();

    final query = database.select(database.expenseCategories).join([
      leftOuterJoin(
        database.transactions,
        database.transactions.category.equalsExp(
          database.expenseCategories.name,
        ) &
            database.transactions.type.equals('expense'),
      ),
    ])
      ..addColumns([usageCount])
      ..groupBy([database.expenseCategories.id])
      ..orderBy([
        OrderingTerm(expression: usageCount, mode: OrderingMode.desc),
        OrderingTerm.asc(database.expenseCategories.name),
      ]);

    return query.watch().map(
          (rows) => rows
              .map(
                (row) => ExpenseCategoryUsage(
                  category: row.readTable(database.expenseCategories),
                  usageCount: row.read(usageCount) ?? 0,
                ),
              )
              .toList(),
        );
  }

  Future<int> addCategory(String name) async {
    final normalizedName = name.trim().replaceAll(RegExp(r'\s+'), ' ');

    if (normalizedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Le nom est obligatoire.');
    }
    if (normalizedName.length > 50) {
      throw ArgumentError.value(
        name,
        'name',
        'Le nom ne doit pas dépasser 50 caractères.',
      );
    }

    final existingCategories =
        await database.select(database.expenseCategories).get();
    final alreadyExists = existingCategories.any(
      (category) =>
          category.name.toLowerCase() == normalizedName.toLowerCase(),
    );

    if (alreadyExists) {
      throw StateError('Cette catégorie existe déjà.');
    }

    return database.into(database.expenseCategories).insert(
          ExpenseCategoriesCompanion.insert(
            name: normalizedName,
            isDefault: const Value(false),
          ),
        );
  }

  Future<void> deleteCategory(int categoryId) async {
    final category = await (database.select(database.expenseCategories)
          ..where((item) => item.id.equals(categoryId)))
        .getSingleOrNull();

    if (category == null) return;
    if (category.isDefault) {
      throw StateError('Les catégories par défaut ne peuvent pas être supprimées.');
    }

    await database.transaction(() async {
      // Keep old transactions readable and do not lose their financial data.
      await (database.update(database.transactions)
            ..where((item) => item.category.equals(category.name)))
          .write(const TransactionsCompanion(category: Value(null)));
      await (database.delete(database.expenseCategories)
            ..where((item) => item.id.equals(categoryId)))
          .go();
    });
  }
}
