import 'package:drift/drift.dart';

import '../app_database.dart';

/// Signed effect of a transaction on its wallet, for the table alias `t`.
/// Every balance must use this expression so all screens and checks agree.
const String _signedAmountSql = '''
  CASE
    WHEN t.type IN ('initial_balance', 'income', 'savings_transfer_in',
      'loan_repayment_in', 'debt_repayment_reversal_in')
      THEN t.amount
    WHEN t.type IN ('expense', 'savings_transfer_out',
      'debt_repayment_out', 'loan_repayment_reversal_out')
      THEN -t.amount
    ELSE 0
  END
''';

class WalletBalance {
  final int id;
  final String name;
  final String type;
  final int balance;
  final DateTime createdAt;

  const WalletBalance({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    required this.createdAt,
  });
}

/// Longest texts accepted by the `wallets` table.
const maxWalletNameLength = 80;
const maxWalletTypeLength = 30;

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

  Future<void> updateWallet({
    required int walletId,
    required String name,
    required String type,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) throw ArgumentError('Le nom du portefeuille est obligatoire.');

    final updated = await (database.update(database.wallets)
          ..where((wallet) => wallet.id.equals(walletId)))
        .write(WalletsCompanion(
          name: Value(trimmedName),
          type: Value(type),
        ));

    if (updated == 0) throw StateError('Portefeuille introuvable.');
  }

  /// Deletes only an unused wallet. Financial history is never deleted here.
  Future<void> deleteWallet(int walletId) async {
    await database.transaction(() async {
      final wallet = await (database.select(database.wallets)
            ..where((item) => item.id.equals(walletId)))
          .getSingleOrNull();
      if (wallet == null) throw StateError('Portefeuille introuvable.');

      final references = await database.customSelect(
        '''
        SELECT
          (SELECT COUNT(*) FROM transactions WHERE wallet_id = ?) AS transactions_count,
          (SELECT COUNT(*) FROM savings_transactions WHERE wallet_id = ?) AS savings_count,
          (SELECT COUNT(*) FROM debt_loan_repayments WHERE wallet_id = ?) AS repayments_count
        ''',
        variables: [
          Variable.withInt(walletId),
          Variable.withInt(walletId),
          Variable.withInt(walletId),
        ],
        readsFrom: {
          database.transactions,
          database.savingsTransactions,
          database.debtLoanRepayments,
        },
      ).getSingle();

      final hasHistory =
          references.read<int>('transactions_count') > 0 ||
          references.read<int>('savings_count') > 0 ||
          references.read<int>('repayments_count') > 0;

      if (hasHistory) {
        throw StateError(
          'Ce portefeuille possède déjà des opérations. '
          'Sa suppression est bloquée afin de protéger votre historique financier.',
        );
      }

      await (database.delete(database.wallets)
            ..where((item) => item.id.equals(walletId)))
          .go();
    });
  }

  Future<int> getBalance(int walletId) async {
    final row = await database.customSelect(
      '''
      SELECT COALESCE(SUM($_signedAmountSql), 0) AS balance
      FROM transactions t
      WHERE t.wallet_id = ?
      ''',
      variables: [Variable.withInt(walletId)],
      readsFrom: {database.transactions},
    ).getSingle();
    return row.read<int>('balance');
  }

  Stream<List<WalletBalance>> watchWalletsWithBalances() {
    return database.customSelect(
      '''
      SELECT
        w.id,
        w.name,
        w.type,
        w.created_at,
        COALESCE(SUM($_signedAmountSql), 0) AS balance
      FROM wallets w
      LEFT JOIN transactions t ON t.wallet_id = w.id
      GROUP BY w.id, w.name, w.type, w.created_at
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
          createdAt: row.read<DateTime>('created_at'),
        );
      }).toList();
    });
  }
}
