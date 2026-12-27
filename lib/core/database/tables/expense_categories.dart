import 'package:drift/drift.dart';

class ExpenseCategories extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text().withLength(min: 1, max: 50).unique()();

  BoolColumn get isDefault =>
      boolean().withDefault(const Constant(false))();

  /// Monthly spending limit in FCFA. Null means no limit.
  IntColumn get monthlyLimit => integer().nullable()();

  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
}
