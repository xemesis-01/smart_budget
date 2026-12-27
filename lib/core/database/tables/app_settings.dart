import 'package:drift/drift.dart';

/// Settings that belong to the financial data and follow it in backups.
class AppSettings extends Table {
  TextColumn get key => text()();

  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
