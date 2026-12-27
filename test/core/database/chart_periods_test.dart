import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/core/database/services/savings_service.dart';
import 'package:smart_budget/core/database/services/statistics_service.dart';
import 'package:smart_budget/core/database/services/transaction_service.dart';
import 'package:smart_budget/core/database/services/wallet_service.dart';

void main() {
  late AppDatabase database;
  late StatisticsService statistics;
  late SavingsService savings;
  late int walletId;
  late int goalId;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    statistics = StatisticsService(database);
    savings = SavingsService(database);
    walletId = await WalletService(database)
        .createWallet(name: 'Espèces', type: 'Espèces', initialBalance: 0);
    goalId = await savings.createGoal(name: 'Moto', targetAmount: 100000);
  });

  tearDown(() => database.close());

  Future<void> record(DateTime date, int amount) async {
    await TransactionService(database).addIncome(
      walletId: walletId,
      amount: amount,
      description: '',
      date: date,
    );
    await database.into(database.savingsTransactions).insert(
          SavingsTransactionsCompanion.insert(
            goalId: goalId,
            amount: amount,
            type: 'deposit',
            date: Value(date),
          ),
        );
  }

  test('un dernier mois incomplet reste dans les graphiques', () async {
    await record(DateTime(2026, 1, 10), 100);
    await record(DateTime(2026, 3, 14, 18), 30);
    final start = DateTime(2026);
    final end = DateTime(2026, 3, 16);

    final comparison = await statistics
        .watchComparison(start: start, end: end, monthlyBuckets: true)
        .first;
    expect([for (final p in comparison) p.label], ['Jan', 'Fév', 'Mar']);
    expect([for (final p in comparison) p.income], [100, 0, 30]);

    final evolution = await savings
        .watchEvolution(start: start, end: end, monthlyBuckets: true)
        .first;
    expect([for (final p in evolution) p.amount], [100, 100, 130]);
  });

  test('un mois complet n’ajoute pas le mois suivant', () async {
    final comparison = await statistics
        .watchComparison(
          start: DateTime(2026),
          end: DateTime(2026, 3),
          monthlyBuckets: true,
        )
        .first;
    expect([for (final p in comparison) p.label], ['Jan', 'Fév']);
  });

  /// Only meaningful where clocks change: run with TZ=Europe/Paris.
  for (final month in [3, 10]) {
    test('le changement d’heure ne cache aucun jour (mois $month)', () async {
      for (var day = 1; day <= 31; day++) {
        await record(DateTime(2026, month, day, 12), 1);
      }
      final start = DateTime(2026, month);
      final end = DateTime(2026, month + 1);

      final comparison = await statistics
          .watchComparison(start: start, end: end, monthlyBuckets: false)
          .first;
      expect(
        [for (final p in comparison) p.label],
        [for (var day = 1; day <= 31; day++) '$day'],
      );
      expect([for (final p in comparison) p.income], List.filled(31, 1));

      final evolution = await savings
          .watchEvolution(start: start, end: end, monthlyBuckets: false)
          .first;
      expect(
        [for (final p in evolution) p.amount],
        [for (var day = 1; day <= 31; day++) day],
      );
    });
  }
}
