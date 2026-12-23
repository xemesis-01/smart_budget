
import 'package:drift/drift.dart';

import '../app_database.dart';

class WalletBalance {
  final int id;
  final String name;
  final String type;
  final int balance;

  const WalletBalance({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
  });
}

class WalletService {
  final AppDatabase database;

  WalletService(this.database);

  Future<int> createWallet({
    required String name,
    required String type,
    required int initialBalance,
  }) async {
    return database.transaction(() async {
      final walletId = await database.into(database.wallets).insert(
            WalletsCompanion.insert(
              name: name.trim(),
              type: type,
            ),
          );

      if (initialBalance > 0) {
        await database.into(database.transactions).insert(
              TransactionsCompanion.insert(
                walletId: walletId,
                amount: initialBalance,
                type: 'initial_balance',
                description: const Value('Solde initial'),
              ),
            );
      }

      return walletId;
    });
  }

  Stream<List<WalletBalance>> watchWalletsWithBalances() {
    return database.customSelect(
      '''
      SELECT
        w.id,
        w.name,
        w.type,
        COALESCE(
          SUM(
            CASE
              WHEN t.type IN ('initial_balance', 'income', 'savings_transfer_in',
                'loan_repayment_in', 'debt_repayment_reversal_in')
                THEN t.amount
              WHEN t.type IN ('expense', 'savings_transfer_out',
                'debt_repayment_out', 'loan_repayment_reversal_out')
                THEN -t.amount
              ELSE 0
            END
          ),
          0
        ) AS balance
      FROM wallets w
      LEFT JOIN transactions t ON t.wallet_id = w.id
      GROUP BY w.id, w.name, w.type
      ORDER BY w.id DESC
      ''',
      readsFrom: {
        database.wallets,
        database.transactions,
      },
    ).watch().map((rows) {
      return rows.map((row) {
        return WalletBalance(
          id: row.read<int>('id'),
          name: row.read<String>('name'),
          type: row.read<String>('type'),
          balance: row.read<int>('balance'),
        );
      }).toList();
    });
  }
}
