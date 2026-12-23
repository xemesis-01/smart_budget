
import 'package:drift/drift.dart';

import 'wallets.dart';

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get walletId => integer().references(
        Wallets,
        #id,
      )();

  IntColumn get amount => integer()();

  TextColumn get type => text()();

  TextColumn get description => text().nullable()();

  DateTimeColumn get date =>
      dateTime().withDefault(currentDateAndTime)();
}
