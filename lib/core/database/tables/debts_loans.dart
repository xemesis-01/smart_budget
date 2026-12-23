import 'package:drift/drift.dart';

class DebtsLoans extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get personName => text().withLength(min: 1, max: 120)();

  /// 'debt' means the user owes money; 'loan' means money is owed to the user.
  TextColumn get type => text().withLength(min: 1, max: 20)();

  IntColumn get initialAmount => integer()();

  TextColumn get description => text().nullable()();

  DateTimeColumn get dueDate => dateTime().nullable()();

  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();

  /// A non-null value means the remaining balance was explicitly abandoned.
  DateTimeColumn get closedAt => dateTime().nullable()();

  IntColumn get abandonedAmount =>
      integer().withDefault(const Constant(0))();

  TextColumn get abandonmentReason => text().nullable()();
}
