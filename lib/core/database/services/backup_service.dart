import 'dart:io';

import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../app_database.dart';
import '../database_file.dart';

class PreparedBackup {
  const PreparedBackup({required this.file});

  final File file;
}

/// An automatic copy kept in the private folder of the app.
class WeeklyBackup {
  const WeeklyBackup({required this.file, required this.createdAt});

  final File file;
  final DateTime createdAt;
}

/// The restoration failed after the database was closed. The current data is
/// kept, but the app must be restarted to use it.
class RestartRequiredException implements Exception {
  const RestartRequiredException(this.cause);

  final Object cause;

  @override
  String toString() => 'RestartRequiredException: $cause';
}

class BackupService {
  const BackupService._();
  static bool _weeklyBackupInProgress = false;

  static Future<DateTime?> getLastWeeklyBackupDate() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final weeklyDirectory = Directory(
      p.join(documentsDirectory.path, 'weekly_backups'),
    );

    if (!await weeklyDirectory.exists()) return null;

    final markerFile = File(
      p.join(weeklyDirectory.path, '.last_weekly_backup'),
    );
    if (!await markerFile.exists()) return null;

    final markerValue = await markerFile.readAsString();
    final lastBackup = DateTime.tryParse(markerValue.trim());
    if (lastBackup == null) return null;

    var hasBackupFile = false;
    await for (final entity in weeklyDirectory.list()) {
      if (entity is File &&
          p.basename(entity.path).startsWith('smart_budget_weekly_') &&
          p.extension(entity.path) == '.sqlite' &&
          await entity.length() > 0) {
        hasBackupFile = true;
        break;
      }
    }

    return hasBackupFile ? lastBackup : null;
  }

  /// Automatic copies that can be restored, most recent first.
  static Future<List<WeeklyBackup>> getWeeklyBackups() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final weeklyDirectory = Directory(
      p.join(documentsDirectory.path, 'weekly_backups'),
    );
    if (!await weeklyDirectory.exists()) return [];

    final backups = <WeeklyBackup>[];
    await for (final entity in weeklyDirectory.list()) {
      if (entity is! File || await entity.length() == 0) continue;
      final match = RegExp(
        r'^smart_budget_weekly_(\d{8})_(\d{6})_\d+\.sqlite$',
      ).firstMatch(p.basename(entity.path));
      if (match == null) continue;
      backups.add(WeeklyBackup(
        file: entity,
        createdAt: DateTime.parse('${match[1]}T${match[2]}'),
      ));
    }
    return backups..sort((a, b) => b.file.path.compareTo(a.file.path));
  }

  static Future<void> createWeeklyBackupIfDue({
    required AppDatabase database,
  }) async {
    if (_weeklyBackupInProgress) return;
    _weeklyBackupInProgress = true;

    File? backupFile;

    try {
      final documentsDirectory = await getApplicationDocumentsDirectory();
      final weeklyDirectory = Directory(
        p.join(documentsDirectory.path, 'weekly_backups'),
      );
      await weeklyDirectory.create(recursive: true);

      final markerFile = File(
        p.join(weeklyDirectory.path, '.last_weekly_backup'),
      );
      final now = DateTime.now();

      if (await markerFile.exists()) {
        final markerValue = await markerFile.readAsString();
        final lastBackup = DateTime.tryParse(markerValue.trim());
        if (lastBackup != null &&
            now.difference(lastBackup) < const Duration(days: 7)) {
          return;
        }
      }

      final timestamp = '${now.year}'
          '${now.month.toString().padLeft(2, '0')}'
          '${now.day.toString().padLeft(2, '0')}_'
          '${now.hour.toString().padLeft(2, '0')}'
          '${now.minute.toString().padLeft(2, '0')}'
          '${now.second.toString().padLeft(2, '0')}_'
          '${now.microsecond.toString().padLeft(6, '0')}';
      backupFile = File(
        p.join(weeklyDirectory.path, 'smart_budget_weekly_$timestamp.sqlite'),
      );

      final escapedPath = backupFile.path.replaceAll("'", "''");
      await database.customStatement("VACUUM INTO '$escapedPath'");

      if (!await backupFile.exists() || await backupFile.length() == 0) {
        throw StateError('La sauvegarde hebdomadaire est vide ou absente.');
      }

      await markerFile.writeAsString(now.toIso8601String(), flush: true);
      await _keepLatestWeeklyBackups(weeklyDirectory);
    } catch (_) {
      if (backupFile != null && await backupFile.exists()) {
        await backupFile.delete();
      }
      rethrow;
    } finally {
      _weeklyBackupInProgress = false;
    }
  }

  static Future<void> _keepLatestWeeklyBackups(
    Directory directory,
  ) async {
    final backups = <File>[];

    await for (final entity in directory.list()) {
      if (entity is File &&
          p.basename(entity.path).startsWith('smart_budget_weekly_') &&
          p.extension(entity.path) == '.sqlite') {
        backups.add(entity);
      }
    }

    backups.sort((a, b) => b.path.compareTo(a.path));

    for (final oldBackup in backups.skip(4)) {
      await oldBackup.delete();
    }
  }


  static Future<Uri?> createManualBackup({
    required AppDatabase database,
  }) async {
    final temporaryDirectory = await getTemporaryDirectory();
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final temporaryFile = File(
      p.join(temporaryDirectory.path, 'smart_budget_backup_$timestamp.sqlite'),
    );

    try {
      final escapedPath = temporaryFile.path.replaceAll("'", "''");

      // VACUUM INTO creates a consistent snapshot of the open SQLite database.
      await database.customStatement("VACUUM INTO '$escapedPath'");

      if (!await temporaryFile.exists()) {
        throw StateError('Le fichier de sauvegarde n’a pas été créé.');
      }

      final bytes = await temporaryFile.readAsBytes();
      if (bytes.isEmpty) {
        throw StateError('Le fichier de sauvegarde est vide.');
      }

      final now = DateTime.now();
      final fileName = 'smart_budget_${now.year}'
          '${now.month.toString().padLeft(2, '0')}'
          '${now.day.toString().padLeft(2, '0')}_'
          '${now.hour.toString().padLeft(2, '0')}'
          '${now.minute.toString().padLeft(2, '0')}.sqlite';

      return await FilePicker.saveFile(
        dialogTitle: 'Enregistrer la sauvegarde Smart Budget',
        fileName: fileName,
        bytes: bytes,
        mimeType: 'application/vnd.sqlite3',
      );
    } finally {
      if (await temporaryFile.exists()) {
        await temporaryFile.delete();
      }
    }
  }

  static Future<PreparedBackup?> prepareRestore() async {
    final selectedFile = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['sqlite', 'db'],
    );

    if (selectedFile == null) return null;

    return _prepare(selectedFile.readAsByteStream());
  }

  /// Checks a copy of [backup]; the automatic copy itself is never modified.
  static Future<PreparedBackup> prepareWeeklyRestore(WeeklyBackup backup) =>
      _prepare(backup.file.openRead());

  static Future<PreparedBackup> _prepare(Stream<List<int>> content) async {
    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final stagedFile = File(
      p.join(directory.path, 'smart_budget_restore_$timestamp.sqlite'),
    );

    try {
      final sink = stagedFile.openWrite();
      try {
        await sink.addStream(content);
        await sink.flush();
      } finally {
        await sink.close();
      }

      if (!await stagedFile.exists() || await stagedFile.length() == 0) {
        throw const FormatException('Le fichier sélectionné est vide.');
      }

      await validateAndUpgradeDatabase(stagedFile);
      return PreparedBackup(file: stagedFile);
    } catch (_) {
      if (await stagedFile.exists()) {
        await stagedFile.delete();
      }
      rethrow;
    }
  }

  static Future<void> discardPreparedBackup(PreparedBackup backup) async {
    if (await backup.file.exists()) {
      await backup.file.delete();
    }
  }

  /// Reads the schema version from the SQLite header, without opening the file
  /// through Drift, which would create or migrate tables.
  static Future<int> _readSchemaVersion(File file) async {
    final reader = await file.open();
    try {
      final header = await reader.read(100);
      const signature = 'SQLite format 3';
      if (header.length < 100 ||
          String.fromCharCodes(header.take(signature.length)) != signature) {
        throw const FormatException(
          'Le fichier sélectionné n’est pas une base SQLite.',
        );
      }
      return ByteData.sublistView(header).getUint32(60);
    } finally {
      await reader.close();
    }
  }

  /// Validates the staged copy, never the file chosen by the user. Opening it
  /// migrates older backups and removes movements of deleted savings goals.
  @visibleForTesting
  static Future<void> validateAndUpgradeDatabase(File file) async {
    final backupVersion = await _readSchemaVersion(file);
    AppDatabase? validationDatabase;

    try {
      validationDatabase = AppDatabase.forTesting(NativeDatabase(file));

      if (backupVersion < 1 ||
          backupVersion > validationDatabase.schemaVersion) {
        throw FormatException(
          'Version de sauvegarde non prise en charge : $backupVersion.',
        );
      }

      final integrityRow = await validationDatabase
          .customSelect('PRAGMA integrity_check')
          .getSingle();
      final integrity = integrityRow.read<String>('integrity_check');

      if (integrity != 'ok') {
        throw const FormatException(
          'La sauvegarde SQLite est endommagée.',
        );
      }

      final tableRows = await validationDatabase.customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      ).get();
      final tableNames = tableRows
          .map((row) => row.read<String>('name'))
          .toSet();

      const requiredTables = {
        'wallets',
        'transactions',
        'expense_categories',
        'savings_goals',
        'savings_transactions',
        'debts_loans',
        'debt_loan_repayments',
        'monthly_budgets',
        'app_settings',
      };

      if (!tableNames.containsAll(requiredTables)) {
        throw const FormatException(
          'La sauvegarde ne contient pas toutes les données Smart Budget.',
        );
      }

      final foreignKeyErrors = await validationDatabase
          .customSelect('PRAGMA foreign_key_check')
          .get();

      if (foreignKeyErrors.isNotEmpty) {
        throw const FormatException(
          'La sauvegarde contient des relations de données invalides.',
        );
      }
    } finally {
      await validationDatabase?.close();
    }
  }

  static Future<void> restorePreparedBackup({
    required AppDatabase database,
    required PreparedBackup backup,
  }) async {
    final directory = await getApplicationDocumentsDirectory();
    final databaseFile = databaseFileIn(directory);
    final rollbackFile = newRollbackFileIn(directory);

    try {
      if (!await databaseFile.exists()) {
        throw StateError('La base de données actuelle est introuvable.');
      }

      try {
        await _replaceDatabase(
          database: database,
          databaseFile: databaseFile,
          rollbackFile: rollbackFile,
          backupFile: backup.file,
        );
      } catch (error, stackTrace) {
        // The connection is closed: only a new start can open the data again.
        Error.throwWithStackTrace(RestartRequiredException(error), stackTrace);
      }
    } finally {
      try {
        await discardPreparedBackup(backup);
      } catch (_) {
        // A leftover copy must not hide the result of the restoration.
      }
    }
  }

  static Future<void> _replaceDatabase({
    required AppDatabase database,
    required File databaseFile,
    required File rollbackFile,
    required File backupFile,
  }) async {
    var originalDatabaseMoved = false;

    try {
      // Close Drift first so SQLite flushes committed data before the file move.
      await database.close();

      final walFile = File('${databaseFile.path}-wal');
      final shmFile = File('${databaseFile.path}-shm');
      if (await walFile.exists()) await walFile.delete();
      if (await shmFile.exists()) await shmFile.delete();

      // Keep the current database under a rollback name until replacement
      // succeeds. `recoverInterruptedRestore` finds it if the app is killed.
      await databaseFile.rename(rollbackFile.path);
      originalDatabaseMoved = true;

      await backupFile.rename(databaseFile.path);
    } catch (_) {
      if (originalDatabaseMoved && await rollbackFile.exists()) {
        if (await databaseFile.exists()) await databaseFile.delete();
        await rollbackFile.rename(databaseFile.path);
      }
      rethrow;
    }

    // The replacement is complete; the previous database is no longer needed.
    try {
      if (await rollbackFile.exists()) await rollbackFile.delete();
    } catch (_) {
      // The restored data is in place: a leftover file is not a failure.
    }
  }
}
