import 'package:drift/drift.dart';

import '../app_database.dart';
import 'wallet_service.dart';

class DebtLoanRecord {
  final int id;
  final String personName;
  final String type;
  final int initialAmount;
  final int repaidAmount;
  final int abandonedAmount;
  final int remainingAmount;
  final String? description;
  final DateTime createdAt;
  final DateTime? dueDate;
  final DateTime? closedAt;
  final String? abandonmentReason;

  const DebtLoanRecord({
    required this.id,
    required this.personName,
    required this.type,
    required this.initialAmount,
    required this.repaidAmount,
    required this.abandonedAmount,
    required this.remainingAmount,
    required this.description,
    required this.createdAt,
    required this.dueDate,
    required this.closedAt,
    required this.abandonmentReason,
  });

  bool get isAbandoned => closedAt != null && abandonedAmount > 0;
  bool get isCompleted => remainingAmount == 0 && !isAbandoned;

  bool get isOverdue {
    if (dueDate == null || remainingAmount <= 0 || closedAt != null) {
      return false;
    }
    final today = DateTime.now();
    final due = dueDate!;
    return DateTime(due.year, due.month, due.day)
        .isBefore(DateTime(today.year, today.month, today.day));
  }

  String get status {
    if (isAbandoned) return 'abandoned';
    if (isCompleted) return 'completed';
    if (isOverdue) return 'overdue';
    return 'in_progress';
  }
}

class DebtLoanRepaymentRecord {
  final int id;
  final int debtLoanId;
  final int? walletId;
  final int? walletTransactionId;
  final int? cancellationTransactionId;
  final int amount;
  final DateTime date;
  final String? description;
  final String status;
  final DateTime? cancelledAt;

  const DebtLoanRepaymentRecord({
    required this.id,
    required this.debtLoanId,
    required this.walletId,
    required this.walletTransactionId,
    required this.cancellationTransactionId,
    required this.amount,
    required this.date,
    required this.description,
    required this.status,
    required this.cancelledAt,
  });
}

/// What is still owed, over the open files.
class DebtLoanTotals {
  final int toRepay;
  final int toReceive;

  const DebtLoanTotals({required this.toRepay, required this.toReceive});
}

class DebtLoanService {
  final AppDatabase database;

  DebtLoanService(this.database);

  Future<List<DebtLoanRecord>> getDossiers({String? type}) async =>
      _records(await _dossiersQuery(type).get());

  Stream<DebtLoanTotals> watchTotals() =>
      _dossiersQuery(null).watch().map((rows) {
        final records = _records(rows).where((item) => item.closedAt == null);
        int total(String type) => records
            .where((item) => item.type == type)
            .fold(0, (sum, item) => sum + item.remainingAmount);
        return DebtLoanTotals(
          toRepay: total('debt'),
          toReceive: total('loan'),
        );
      });

  Selectable<QueryRow> _dossiersQuery(String? type) => database.customSelect(
      '''
      SELECT d.*,
        COALESCE(SUM(
          CASE WHEN r.status = 'active' THEN r.amount ELSE 0 END
        ), 0) AS repaid_amount
      FROM debts_loans d
      LEFT JOIN debt_loan_repayments r ON r.debt_loan_id = d.id
      ${type == null ? '' : 'WHERE d.type = ?'}
      GROUP BY d.id
      ORDER BY d.created_at DESC, d.id DESC
      ''',
      variables: type == null ? [] : [Variable.withString(type)],
      readsFrom: {database.debtsLoans, database.debtLoanRepayments},
    );

  List<DebtLoanRecord> _records(List<QueryRow> rows) => rows.map((row) {
      final initialAmount = row.read<int>('initial_amount');
      final repaidAmount = row.read<int>('repaid_amount');
      final abandonedAmount = row.read<int>('abandoned_amount');
      return DebtLoanRecord(
        id: row.read<int>('id'),
        personName: row.read<String>('person_name'),
        type: row.read<String>('type'),
        initialAmount: initialAmount,
        repaidAmount: repaidAmount,
        abandonedAmount: abandonedAmount,
        remainingAmount:
            (initialAmount - repaidAmount - abandonedAmount).clamp(0, initialAmount).toInt(),
        description: row.readNullable<String>('description'),
        createdAt: row.read<DateTime>('created_at'),
        dueDate: row.readNullable<DateTime>('due_date'),
        closedAt: row.readNullable<DateTime>('closed_at'),
        abandonmentReason: row.readNullable<String>('abandonment_reason'),
      );
    }).toList();

  Future<List<DebtLoanRepaymentRecord>> getRepayments(int dossierId) async {
    final rows = await (database.select(database.debtLoanRepayments)
          ..where((r) => r.debtLoanId.equals(dossierId))
          ..orderBy([(r) => OrderingTerm.desc(r.date), (r) => OrderingTerm.desc(r.id)]))
        .get();

    return rows.map((row) => DebtLoanRepaymentRecord(
      id: row.id,
      debtLoanId: row.debtLoanId,
      walletId: row.walletId,
      walletTransactionId: row.walletTransactionId,
      cancellationTransactionId: row.cancellationTransactionId,
      amount: row.amount,
      date: row.date,
      description: row.description,
      status: row.status,
      cancelledAt: row.cancelledAt,
    )).toList();
  }

  Future<int> createDossier({
    required String personName,
    required String type,
    required int initialAmount,
    DateTime? dueDate,
    String? description,
  }) async {
    _validateDossier(personName, type, initialAmount);
    return database.into(database.debtsLoans).insert(
      DebtsLoansCompanion.insert(
        personName: personName.trim(),
        type: type,
        initialAmount: initialAmount,
        dueDate: Value(dueDate),
        description: Value(_clean(description)),
      ),
    );
  }

  Future<void> updateDossier({
    required int id,
    required String personName,
    required String type,
    required int initialAmount,
    DateTime? dueDate,
    String? description,
  }) async {
    _validateDossier(personName, type, initialAmount);

    await database.transaction(() async {
      final dossier = await (database.select(database.debtsLoans)
            ..where((d) => d.id.equals(id)))
          .getSingleOrNull();
      if (dossier == null) throw StateError('Dossier introuvable.');
      if (dossier.closedAt != null) {
        throw StateError('Un dossier clôturé ne peut plus être modifié.');
      }

      final totals = await _repaymentTotals(id);
      // Existing wallet movements were recorded in the direction of this type.
      if (type != dossier.type && totals.active + totals.cancelled > 0) {
        throw StateError(
          'Le type ne peut plus être modifié après un remboursement.',
        );
      }
      if (initialAmount < totals.active + dossier.abandonedAmount) {
        throw StateError(
          'Le montant initial ne peut pas être inférieur aux remboursements déjà enregistrés.',
        );
      }

      await (database.update(database.debtsLoans)..where((d) => d.id.equals(id)))
          .write(DebtsLoansCompanion(
        personName: Value(personName.trim()),
        type: Value(type),
        initialAmount: Value(initialAmount),
        dueDate: Value(dueDate),
        description: Value(_clean(description)),
      ));
    });
  }

  Future<void> addRepayment({
    required int dossierId,
    required int amount,
    int? walletId,
    String? description,
  }) async {
    if (amount <= 0) throw ArgumentError('Le montant doit être supérieur à zéro.');

    await database.transaction(() async {
      final dossier = await (database.select(database.debtsLoans)
            ..where((d) => d.id.equals(dossierId)))
          .getSingleOrNull();
      if (dossier == null) throw StateError('Dossier introuvable.');
      if (dossier.closedAt != null) {
        throw StateError('Ce dossier est déjà clôturé.');
      }

      final totals = await _repaymentTotals(dossierId);
      final remaining = dossier.initialAmount - totals.active - dossier.abandonedAmount;
      if (amount > remaining) {
        throw StateError('Le remboursement dépasse le montant restant.');
      }

      int? walletTransactionId;
      if (walletId != null) {
        if (dossier.type == 'debt') {
          final balance = await _walletBalance(walletId);
          if (balance < amount) {
            throw StateError('Solde du portefeuille insuffisant.');
          }
        }

        walletTransactionId = await database.into(database.transactions).insert(
          TransactionsCompanion.insert(
            walletId: walletId,
            amount: amount,
            type: dossier.type == 'debt'
                ? 'debt_repayment_out'
                : 'loan_repayment_in',
            description: Value(
              dossier.type == 'debt'
                  ? 'Remboursement de dette'
                  : 'Remboursement de prêt reçu',
            ),
          ),
        );
      }

      await database.into(database.debtLoanRepayments).insert(
        DebtLoanRepaymentsCompanion.insert(
          debtLoanId: dossierId,
          walletId: Value(walletId),
          walletTransactionId: Value(walletTransactionId),
          amount: amount,
          description: Value(_clean(description)),
        ),
      );
    });
  }

  /// Keeps the repayment in history and creates an opposite wallet movement.
  Future<void> cancelRepayment(int repaymentId) async {
    await database.transaction(() async {
      final repayment = await (database.select(database.debtLoanRepayments)
            ..where((r) => r.id.equals(repaymentId)))
          .getSingleOrNull();
      if (repayment == null) throw StateError('Remboursement introuvable.');
      if (repayment.status == 'cancelled') {
        throw StateError('Ce remboursement est déjà annulé.');
      }
      final dossier = await (database.select(database.debtsLoans)
            ..where((d) => d.id.equals(repayment.debtLoanId)))
          .getSingleOrNull();
      if (dossier == null) throw StateError('Dossier introuvable.');
      if (dossier.closedAt != null) {
        throw StateError('Impossible d’annuler un remboursement après l’abandon du solde.');
      }

      int? reversalId;
      if (repayment.walletId != null && repayment.walletTransactionId != null) {
        final original = await (database.select(database.transactions)
              ..where((t) => t.id.equals(repayment.walletTransactionId!)))
            .getSingleOrNull();
        if (original != null) {
          final isOutgoing = original.type == 'debt_repayment_out';
          reversalId = await database.into(database.transactions).insert(
            TransactionsCompanion.insert(
              walletId: repayment.walletId!,
              amount: repayment.amount,
              type: isOutgoing
                  ? 'debt_repayment_reversal_in'
                  : 'loan_repayment_reversal_out',
              description: Value(
                isOutgoing
                    ? 'Annulation de remboursement de dette'
                    : 'Annulation de remboursement de prêt reçu',
              ),
            ),
          );
        }
      }

      await (database.update(database.debtLoanRepayments)
            ..where((r) => r.id.equals(repaymentId)))
          .write(DebtLoanRepaymentsCompanion(
        status: const Value('cancelled'),
        cancelledAt: Value(DateTime.now()),
        cancellationTransactionId: Value(reversalId),
      ));
    });
  }

  Future<void> abandonRemaining({
    required int dossierId,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw ArgumentError('Le motif de l’abandon est obligatoire.');
    }

    await database.transaction(() async {
      final dossier = await (database.select(database.debtsLoans)
            ..where((d) => d.id.equals(dossierId)))
          .getSingleOrNull();
      if (dossier == null) throw StateError('Dossier introuvable.');
      if (dossier.closedAt != null) {
        throw StateError('Ce dossier est déjà clôturé.');
      }

      final totals = await _repaymentTotals(dossierId);
      final remaining = dossier.initialAmount - totals.active;
      if (remaining <= 0) {
        throw StateError('Ce dossier ne possède aucun solde à abandonner.');
      }

      await (database.update(database.debtsLoans)
            ..where((d) => d.id.equals(dossierId)))
          .write(DebtsLoansCompanion(
        abandonedAmount: Value(remaining),
        abandonmentReason: Value(reason.trim()),
        closedAt: Value(DateTime.now()),
      ));
    });
  }

  /// The caller must obtain confirmation and validate the app PIN before calling.
  /// Wallet transactions are deliberately retained and detached from the dossier.
  Future<void> deleteDossier(int dossierId) async {
    await database.transaction(() async {
      final dossier = await (database.select(database.debtsLoans)
            ..where((d) => d.id.equals(dossierId)))
          .getSingleOrNull();
      if (dossier == null) throw StateError('Dossier introuvable.');

      final label = dossier.type == 'debt'
          ? 'Remboursement de dette'
          : 'Remboursement de prêt reçu';
      final repayments = await (database.select(database.debtLoanRepayments)
            ..where((r) => r.debtLoanId.equals(dossierId)))
          .get();

      for (final repayment in repayments) {
        final transactionDescriptions = <int, String>{
          if (repayment.walletTransactionId != null)
            repayment.walletTransactionId!: '$label · dossier supprimé',
          if (repayment.cancellationTransactionId != null)
            repayment.cancellationTransactionId!:
                'Annulation de $label · dossier supprimé',
        };
        for (final entry in transactionDescriptions.entries) {
          await (database.update(database.transactions)
                ..where((t) => t.id.equals(entry.key)))
              .write(TransactionsCompanion(
            description: Value(entry.value),
          ));
        }
      }

      // Delete the dedicated repayment history explicitly. Wallet transactions
      // remain untouched so their effect on wallet balances is preserved.
      await (database.delete(database.debtLoanRepayments)
            ..where((r) => r.debtLoanId.equals(dossierId)))
          .go();

      await (database.delete(database.debtsLoans)
            ..where((d) => d.id.equals(dossierId)))
          .go();
    });
  }

  Future<({int active, int cancelled})> _repaymentTotals(int dossierId) async {
    final row = await database.customSelect(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN status = 'active' THEN amount ELSE 0 END), 0) AS active,
        COALESCE(SUM(CASE WHEN status = 'cancelled' THEN amount ELSE 0 END), 0) AS cancelled
      FROM debt_loan_repayments
      WHERE debt_loan_id = ?
      ''',
      variables: [Variable.withInt(dossierId)],
      readsFrom: {database.debtLoanRepayments},
    ).getSingle();
    return (
      active: row.read<int>('active'),
      cancelled: row.read<int>('cancelled'),
    );
  }

  Future<int> _walletBalance(int walletId) =>
      WalletService(database).getBalance(walletId);

  void _validateDossier(String personName, String type, int amount) {
    if (personName.trim().isEmpty) {
      throw ArgumentError('Le nom de la personne est obligatoire.');
    }
    if (type != 'debt' && type != 'loan') {
      throw ArgumentError('Le type de dossier est invalide.');
    }
    if (amount <= 0) {
      throw ArgumentError('Le montant doit être supérieur à zéro.');
    }
  }

  String? _clean(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
