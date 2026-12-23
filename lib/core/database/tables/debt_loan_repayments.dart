import 'package:drift/drift.dart';

import 'debts_loans.dart';
import 'transactions.dart';
import 'wallets.dart';

class DebtLoanRepayments extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get debtLoanId => integer().references(
        DebtsLoans,
        #id,
        onDelete: KeyAction.cascade,
      )();

  IntColumn get walletId => integer()
      .nullable()
      .references(Wallets, #id, onDelete: KeyAction.setNull)();

  /// Links the wallet movement created by this repayment.
  /// The wallet transaction remains even if the dossier is deleted.
  IntColumn get walletTransactionId => integer()
      .nullable()
      .references(Transactions, #id, onDelete: KeyAction.setNull)();

  /// Links the compensating wallet movement when a repayment is cancelled.
  IntColumn get cancellationTransactionId => integer()
      .nullable()
      .references(Transactions, #id, onDelete: KeyAction.setNull)();

  IntColumn get amount => integer()();

  DateTimeColumn get date =>
      dateTime().withDefault(currentDateAndTime)();

  TextColumn get description => text().nullable()();

  /// 'active' or 'cancelled'. Cancelled rows remain for audit history.
  TextColumn get status =>
      text().withDefault(const Constant('active'))();

  DateTimeColumn get cancelledAt => dateTime().nullable()();
}
