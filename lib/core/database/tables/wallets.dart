
import 'package:drift/drift.dart';

class Wallets extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text().withLength(
        min: 1,
        max: 80,
      )();

  TextColumn get type => text().withLength(
        min: 1,
        max: 30,
      )();

  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
}
