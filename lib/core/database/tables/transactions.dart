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

  /// Category name snapshot. Kept as text so transaction history remains
  /// readable even if a user later removes a category.
  TextColumn get category => text().nullable()();

  TextColumn get description => text().nullable()();

  DateTimeColumn get date =>
      dateTime().withDefault(currentDateAndTime)();
}
