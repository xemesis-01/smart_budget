import 'package:drift/drift.dart';

import 'savings_goals.dart';
import 'wallets.dart';

class SavingsTransactions extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get goalId => integer().references(
        SavingsGoals,
        #id,
        onDelete: KeyAction.cascade,
      )();

  IntColumn get walletId => integer()
      .nullable()
      .references(Wallets, #id)();

  IntColumn get amount => integer()();

  TextColumn get type => text()();

  TextColumn get description => text().nullable()();

  DateTimeColumn get date =>
      dateTime().withDefault(currentDateAndTime)();
}
