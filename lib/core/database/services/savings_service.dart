import 'package:drift/drift.dart';

import '../app_database.dart';
import 'wallet_service.dart';

class SavingsGoalBalance {
  final int id;
  final String name;
  final int targetAmount;
  final int savedAmount;
  final DateTime createdAt;
  final DateTime? deadline;

  const SavingsGoalBalance({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.savedAmount,
    required this.createdAt,
    required this.deadline,
  });

  bool get isCompleted => savedAmount >= targetAmount;

  /// The deadline day itself still counts.
  bool isLate({DateTime? now}) {
    final due = deadline;
    if (due == null || isCompleted) return false;
    final today = now ?? DateTime.now();
    return DateTime(due.year, due.month, due.day)
        .isBefore(DateTime(today.year, today.month, today.day));
  }

  /// What to save each month until the deadline, the current month included.
  /// Null without a deadline, when it is over or when the goal is reached.
  int? monthlyAmountNeeded({DateTime? now}) {
    final due = deadline;
    if (due == null || isCompleted || isLate(now: now)) return null;
    final today = now ?? DateTime.now();
    final months =
        (due.year - today.year) * 12 + due.month - today.month + 1;
    return ((targetAmount - savedAmount) / months).ceil();
  }
}

class SavingsSummary {
  final int totalSaved;
  final int totalTarget;
  final int totalGoals;
  final int completedGoals;

  const SavingsSummary({
    required this.totalSaved,
    required this.totalTarget,
    required this.totalGoals,
    required this.completedGoals,
  });

  int get activeGoals => totalGoals - completedGoals;

  int get progressPercent => totalTarget <= 0
      ? 0
      : ((totalSaved / totalTarget) * 100).clamp(0, 100).round();
}

class SavingsOperation {
  final int id;
  final String goalName;
  final int amount;
  final String type;
  final String? description;
  final DateTime date;
  final String? walletName;

  const SavingsOperation({
    required this.id,
    required this.goalName,
    required this.amount,
    required this.type,
    required this.description,
    required this.date,
    required this.walletName,
  });
}

class SavingsEvolutionPoint {
  final String label;
  final int amount;
  final bool hasMovement;
  const SavingsEvolutionPoint({required this.label, required this.amount, required this.hasMovement});
}

class SavingsService {
  final AppDatabase database;

  SavingsService(this.database);

  Stream<SavingsSummary> watchSummary() {
    return database.customSelect('''
      SELECT g.id, g.target_amount,
        COALESCE(SUM(CASE WHEN s.type = 'deposit' THEN s.amount
                          WHEN s.type = 'withdrawal' THEN -s.amount
                          ELSE 0 END), 0) AS saved_amount
      FROM savings_goals g
      LEFT JOIN savings_transactions s ON s.goal_id = g.id
      WHERE g.closed_at IS NULL
      GROUP BY g.id
    ''', readsFrom: {
      database.savingsGoals,
      database.savingsTransactions,
    }).watch().map((rows) {
      var totalSaved = 0;
      var totalTarget = 0;
      var completedGoals = 0;

      for (final row in rows) {
        final saved = row.read<int>('saved_amount');
        final target = row.read<int>('target_amount');
        totalSaved += saved;
        totalTarget += target;
        if (saved >= target) completedGoals++;
      }

      return SavingsSummary(
        totalSaved: totalSaved,
        totalTarget: totalTarget,
        totalGoals: rows.length,
        completedGoals: completedGoals,
      );
    });
  }

  Future<List<SavingsGoalBalance>> getGoals() async {
    final rows = await database.customSelect('''
      SELECT g.id, g.name, g.target_amount, g.created_at, g.deadline,
        COALESCE(SUM(CASE WHEN s.type = 'deposit' THEN s.amount
                          WHEN s.type = 'withdrawal' THEN -s.amount
                          ELSE 0 END), 0) AS saved_amount
      FROM savings_goals g
      LEFT JOIN savings_transactions s ON s.goal_id = g.id
      WHERE g.closed_at IS NULL
      GROUP BY g.id
      ORDER BY g.created_at DESC
    ''').get();

    return rows.map((row) => SavingsGoalBalance(
      id: row.read<int>('id'),
      name: row.read<String>('name'),
      targetAmount: row.read<int>('target_amount'),
      savedAmount: row.read<int>('saved_amount'),
      createdAt: row.read<DateTime>('created_at'),
      deadline: row.readNullable<DateTime>('deadline'),
    )).toList();
  }

  /// Watches the cumulative savings balance throughout the selected period.
  /// The opening balance includes all movements made before [start].
  Stream<List<SavingsEvolutionPoint>> watchEvolution({
    required DateTime start,
    required DateTime end,
    required bool monthlyBuckets,
  }) {
    if (!end.isAfter(start)) {
      throw ArgumentError('La date de fin doit être après la date de début.');
    }
    return database.customSelect('''
      SELECT date, amount, type
      FROM savings_transactions
      WHERE date < ?
      ORDER BY date ASC, id ASC
    ''', variables: [Variable.withDateTime(end)],
      readsFrom: {database.savingsTransactions}).watch().map((rows) {
      var openingBalance = 0;
      final changes = <DateTime, int>{};
      var hasPeriodMovement = false;
      var cursor = monthlyBuckets
          ? DateTime(start.year, start.month)
          : DateTime(start.year, start.month, start.day);
      final limit = monthlyBuckets
          ? DateTime(end.year, end.month)
          : DateTime(end.year, end.month, end.day);
      while (cursor.isBefore(limit)) {
        changes[cursor] = 0;
        cursor = monthlyBuckets
            ? DateTime(cursor.year, cursor.month + 1)
            : cursor.add(const Duration(days: 1));
      }
      for (final row in rows) {
        final date = row.read<DateTime>('date');
        final amount = row.read<int>('amount');
        final type = row.read<String>('type');
        final signed = type == 'deposit' ? amount : -amount;
        if (date.isBefore(start)) {
          openingBalance += signed;
        } else {
          final key = monthlyBuckets
              ? DateTime(date.year, date.month)
              : DateTime(date.year, date.month, date.day);
          if (changes.containsKey(key)) {
            changes[key] = changes[key]! + signed;
            hasPeriodMovement = true;
          }
        }
      }
      const months = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Juin',
        'Juil', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'];
      var balance = openingBalance;
      return changes.entries.map((entry) {
        balance += entry.value;
        final date = entry.key;
        return SavingsEvolutionPoint(
          label: monthlyBuckets ? months[date.month - 1] : date.day.toString(),
          amount: balance,
          hasMovement: hasPeriodMovement,
        );
      }).toList();
    });
  }

  Future<int> getTotalSaved() async {
    final row = await database.customSelect('''
      SELECT COALESCE(SUM(
        CASE WHEN type = 'deposit' THEN amount
             WHEN type = 'withdrawal' THEN -amount ELSE 0 END
      ), 0) AS total FROM savings_transactions
    ''').getSingle();
    return row.read<int>('total');
  }

  Future<List<SavingsOperation>> getRecentOperations({int limit = 5}) async {
    final rows = await database.customSelect('''
      SELECT s.id, g.name AS goal_name, s.amount, s.type,
        s.description, s.date, w.name AS wallet_name
      FROM savings_transactions s
      INNER JOIN savings_goals g ON g.id = s.goal_id
      LEFT JOIN wallets w ON w.id = s.wallet_id
      ORDER BY s.date DESC, s.id DESC
      LIMIT ?
    ''', variables: [Variable.withInt(limit)]).get();

    return rows.map((row) => SavingsOperation(
      id: row.read<int>('id'),
      goalName: row.read<String>('goal_name'),
      amount: row.read<int>('amount'),
      type: row.read<String>('type'),
      description: row.readNullable<String>('description'),
      date: row.read<DateTime>('date'),
      walletName: row.readNullable<String>('wallet_name'),
    )).toList();
  }

  Future<int> createGoal({
    required String name,
    required int targetAmount,
    DateTime? deadline,
  }) {
    if (name.trim().isEmpty || targetAmount <= 0) {
      throw ArgumentError('Nom ou objectif invalide.');
    }
    return database.into(database.savingsGoals).insert(
      SavingsGoalsCompanion.insert(
        name: name.trim(),
        targetAmount: targetAmount,
        deadline: Value(deadline),
      ),
    );
  }

  Future<void> updateGoal({
    required int goalId,
    required String name,
    required int targetAmount,
    DateTime? deadline,
  }) async {
    if (name.trim().isEmpty || targetAmount <= 0) {
      throw ArgumentError('Nom ou montant cible invalide.');
    }
    final updated = await (database.update(database.savingsGoals)
          ..where((goal) => goal.id.equals(goalId) & goal.closedAt.isNull()))
        .write(SavingsGoalsCompanion(
      name: Value(name.trim()),
      targetAmount: Value(targetAmount),
      deadline: Value(deadline),
    ));
    if (updated == 0) throw StateError('Cet objectif n’est plus actif.');
  }

  /// Deletes an active goal and its savings-operation history.
  /// If [walletId] is provided, its remaining saved balance is transferred
  /// into that wallet before the goal is deleted.
  Future<void> deleteGoal(int goalId, {int? walletId}) async {
    await database.transaction(() async {
      final rows = await database.customSelect('''
        SELECT COALESCE(SUM(
          CASE WHEN type = 'deposit' THEN amount
               WHEN type = 'withdrawal' THEN -amount
               ELSE 0 END
        ), 0) AS saved_amount
        FROM savings_transactions
        WHERE goal_id = ?
      ''', variables: [Variable.withInt(goalId)]).get();

      final goal = await (database.select(database.savingsGoals)
            ..where((item) => item.id.equals(goalId) & item.closedAt.isNull()))
          .getSingleOrNull();
      if (goal == null) {
        throw StateError('Cet objectif n’est plus actif.');
      }

      final savedAmount = rows.first.read<int>('saved_amount');
      if (walletId != null && savedAmount > 0) {
        await database.into(database.transactions).insert(
          TransactionsCompanion.insert(
            walletId: walletId,
            amount: savedAmount,
            type: 'savings_transfer_in',
            description: Value('Récupération après suppression de l’objectif : ${goal.name}'),
          ),
        );
      }

      await (database.delete(database.savingsGoals)
            ..where((item) => item.id.equals(goalId) & item.closedAt.isNull()))
          .go();
    });
  }

  /// Closes a completed goal, records its final withdrawal and optionally
  /// transfers the saved amount into a wallet. The goal and its history remain.
  Future<void> closeGoal({required int goalId, int? walletId}) async {
    await database.transaction(() async {
      final goalRows = await database.customSelect('''
        SELECT g.target_amount,
          COALESCE(SUM(CASE WHEN s.type = 'deposit' THEN s.amount
                            WHEN s.type = 'withdrawal' THEN -s.amount
                            ELSE 0 END), 0) AS saved_amount
        FROM savings_goals g
        LEFT JOIN savings_transactions s ON s.goal_id = g.id
        WHERE g.id = ? AND g.closed_at IS NULL
        GROUP BY g.id
      ''', variables: [Variable.withInt(goalId)]).get();
      if (goalRows.isEmpty) throw StateError('Cet objectif n’est plus actif.');
      final saved = goalRows.first.read<int>('saved_amount');
      final target = goalRows.first.read<int>('target_amount');
      if (saved < target) {
        throw StateError('Cet objectif n’a pas encore atteint son montant cible.');
      }

      if (saved > 0) {
        if (walletId != null) {
          await database.into(database.transactions).insert(
            TransactionsCompanion.insert(
              walletId: walletId,
              amount: saved,
              type: 'savings_transfer_in',
              description: Value('Clôture objectif d’épargne'),
            ),
          );
        }
        await database.into(database.savingsTransactions).insert(
          SavingsTransactionsCompanion.insert(
            goalId: goalId,
            walletId: Value(walletId),
            amount: saved,
            type: 'withdrawal',
            description: const Value('Clôture de l’objectif'),
          ),
        );
      }

      await (database.update(database.savingsGoals)
            ..where((goal) => goal.id.equals(goalId)))
          .write(SavingsGoalsCompanion(closedAt: Value(DateTime.now())));
    });
  }

  Future<void> deposit({
    required int goalId,
    required int amount,
    int? walletId,
    String? description,
  }) async {
    if (amount <= 0) throw ArgumentError('Montant invalide.');
    await database.transaction(() async {
      if (walletId != null) {
        final balance = await _walletBalance(walletId);
        if (balance < amount) {
          throw StateError('Solde du portefeuille insuffisant.');
        }
        await database.into(database.transactions).insert(
          TransactionsCompanion.insert(
            walletId: walletId,
            amount: amount,
            type: 'savings_transfer_out',
            description: Value('Versement épargne'),
          ),
        );
      }
      await database.into(database.savingsTransactions).insert(
        SavingsTransactionsCompanion.insert(
          goalId: goalId,
          walletId: Value(walletId),
          amount: amount,
          type: 'deposit',
          description: Value(description),
        ),
      );
    });
  }

  Future<void> withdraw({
    required int goalId,
    required int amount,
    int? walletId,
    String? description,
  }) async {
    if (amount <= 0) throw ArgumentError('Montant invalide.');
    await database.transaction(() async {
      final row = await database.customSelect('''
        SELECT COALESCE(SUM(CASE WHEN type = 'deposit' THEN amount
                                 WHEN type = 'withdrawal' THEN -amount
                                 ELSE 0 END), 0) AS balance
        FROM savings_transactions WHERE goal_id = ?
      ''', variables: [Variable.withInt(goalId)]).getSingle();

      if (row.read<int>('balance') < amount) {
        throw StateError('Solde de cet objectif insuffisant.');
      }

      if (walletId != null) {
        await database.into(database.transactions).insert(
          TransactionsCompanion.insert(
            walletId: walletId,
            amount: amount,
            type: 'savings_transfer_in',
            description: Value('Retrait épargne'),
          ),
        );
      }

      await database.into(database.savingsTransactions).insert(
        SavingsTransactionsCompanion.insert(
          goalId: goalId,
          walletId: Value(walletId),
          amount: amount,
          type: 'withdrawal',
          description: Value(description),
        ),
      );
    });
  }

  Future<int> _walletBalance(int walletId) =>
      WalletService(database).getBalance(walletId);
}
