import 'dart:io';

import 'package:path/path.dart' as p;

const databaseFileName = 'smart_budget.sqlite';

const _rollbackPrefix = 'smart_budget_before_restore_';

File databaseFileIn(Directory directory) =>
    File(p.join(directory.path, databaseFileName));

/// Where the current database waits while a restored one takes its place.
File newRollbackFileIn(Directory directory) => File(p.join(
      directory.path,
      '$_rollbackPrefix${DateTime.now().microsecondsSinceEpoch}.sqlite',
    ));

/// Puts the previous database back when the app was killed in the middle of a
/// restoration. Without this, the app would start on an empty database.
Future<void> recoverInterruptedRestore(Directory directory) async {
  final databaseFile = databaseFileIn(directory);
  if (await databaseFile.exists() || !await directory.exists()) return;

  final rollbackFiles = <File>[];
  await for (final entity in directory.list()) {
    if (entity is File &&
        p.basename(entity.path).startsWith(_rollbackPrefix) &&
        p.extension(entity.path) == '.sqlite' &&
        await entity.length() > 0) {
      rollbackFiles.add(entity);
    }
  }
  if (rollbackFiles.isEmpty) return;

  rollbackFiles.sort((a, b) => b.path.compareTo(a.path));
  await rollbackFiles.first.rename(databaseFile.path);
}
