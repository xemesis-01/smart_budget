import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables/wallets.dart';
import 'tables/transactions.dart';
import 'tables/expense_categories.dart';
import 'tables/savings_goals.dart';
import 'tables/savings_transactions.dart';
import 'tables/debts_loans.dart';
import 'tables/debt_loan_repayments.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Wallets,
    Transactions,
    ExpenseCategories,
    SavingsGoals,
    SavingsTransactions,
    DebtsLoans,
    DebtLoanRepayments,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Creates an isolated database for automated tests.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 6;

  static const List<String> _defaultExpenseCategories = [
    'Alimentation',
    'Transport',
    'Logement',
    'Santé',
    'Éducation',
    'Factures',
    'Shopping',
    'Loisirs',
    'Autres',
  ];

  Future<void> _seedDefaultExpenseCategories() async {
    for (final name in _defaultExpenseCategories) {
      await customStatement(
        'INSERT OR IGNORE INTO expense_categories (name, is_default) VALUES (?, 1)',
        [name],
      );
    }
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await customStatement('''
            CREATE TABLE monthly_budgets (
              month_key TEXT NOT NULL PRIMARY KEY,
              amount INTEGER NOT NULL CHECK (amount >= 0)
            )
          ''');
          await _seedDefaultExpenseCategories();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.createTable(savingsGoals);
            await m.createTable(savingsTransactions);
          }
          if (from < 3) {
            await m.createTable(debtsLoans);
            await m.createTable(debtLoanRepayments);
          }
          if (from < 4) {
            await customStatement('''
              CREATE TABLE monthly_budgets (
                month_key TEXT NOT NULL PRIMARY KEY,
                amount INTEGER NOT NULL CHECK (amount >= 0)
              )
            ''');
          }
          if (from < 5) {
            await m.addColumn(transactions, transactions.category);
            await m.createTable(expenseCategories);
            await _seedDefaultExpenseCategories();
          }
          if (from < 6) {
            await m.addColumn(savingsGoals, savingsGoals.closedAt);
          }
        },
      );
}

final AppDatabase appDatabase = AppDatabase();

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();

    final file = File(
      p.join(directory.path, 'smart_budget.sqlite'),
    );

    return NativeDatabase.createInBackground(file);
  });
}
