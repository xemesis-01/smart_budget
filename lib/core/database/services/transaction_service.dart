import 'package:drift/drift.dart';

import '../app_database.dart';

class TransactionService {
  final AppDatabase database;

  TransactionService(this.database);

  Stream<List<Transaction>> watchTransactions() {
    return (database.select(database.transactions)
          ..orderBy([(transaction) => OrderingTerm.desc(transaction.date)]))
        .watch();
  }

  Future<int> addIncome({
    required int walletId,
    required int amount,
    String? description,
    DateTime? date,
  }) async {
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'Le montant doit être positif.');
    }

    return database.into(database.transactions).insert(
          TransactionsCompanion.insert(
            walletId: walletId,
            amount: amount,
            type: 'income',
            description: Value(
              description == null || description.trim().isEmpty
                  ? null
                  : description.trim(),
            ),
            date: Value(date ?? DateTime.now()),
          ),
        );
  }

  Future<int> addExpense({
    required int walletId,
    required int amount,
    String? description,
    DateTime? date,
  }) async {
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'Le montant doit être positif.');
    }

    return database.into(database.transactions).insert(
          TransactionsCompanion.insert(
            walletId: walletId,
            amount: amount,
            type: 'expense',
            description: Value(
              description == null || description.trim().isEmpty
                  ? null
                  : description.trim(),
            ),
            date: Value(date ?? DateTime.now()),
          ),
        );
  }
}
