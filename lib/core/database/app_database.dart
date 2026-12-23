import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables/wallets.dart';
import 'tables/transactions.dart';
import 'tables/savings_goals.dart';
import 'tables/savings_transactions.dart';
import 'tables/debts_loans.dart';
import 'tables/debt_loan_repayments.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Wallets,
    Transactions,
    SavingsGoals,
    SavingsTransactions,
    DebtsLoans,
    DebtLoanRepayments,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Creates an isolated database for automated tests.
  AppDatabase.forTesting(QueryExecutor executor) : super(executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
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
