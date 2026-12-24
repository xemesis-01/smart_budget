import 'package:drift/drift.dart';

class SavingsGoals extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text().withLength(min: 1, max: 100)();

  IntColumn get targetAmount => integer()();

  DateTimeColumn get deadline => dateTime().nullable()();

  DateTimeColumn get closedAt => dateTime().nullable()();

  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
}
