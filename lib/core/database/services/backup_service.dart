import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../app_database.dart';

class PreparedBackup {
  const PreparedBackup({required this.file});

  final File file;
}

class _BackupValidationDatabase extends AppDatabase {
  _BackupValidationDatabase(File file)
      : super.forTesting(NativeDatabase(file));

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {},
        onUpgrade: (Migrator m, int from, int to) async {
          throw FormatException(
            'Version de sauvegarde non prise en charge : $from.',
          );
        },
      );
}

class BackupService {
  const BackupService._();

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

    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final stagedFile = File(
      p.join(directory.path, 'smart_budget_restore_$timestamp.sqlite'),
    );

    try {
      final sink = stagedFile.openWrite();
      try {
        await sink.addStream(selectedFile.readAsByteStream());
        await sink.flush();
      } finally {
        await sink.close();
      }

      if (!await stagedFile.exists() || await stagedFile.length() == 0) {
        throw const FormatException('Le fichier sélectionné est vide.');
      }

      await _validateDatabase(stagedFile);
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

  static Future<void> _validateDatabase(File file) async {
    AppDatabase? validationDatabase;

    try {
      validationDatabase = _BackupValidationDatabase(file);

      final integrityRow = await validationDatabase
          .customSelect('PRAGMA integrity_check')
          .getSingle();
      final integrity = integrityRow.read<String>('integrity_check');

      if (integrity != 'ok') {
        throw const FormatException(
          'La sauvegarde SQLite est endommagée.',
        );
      }

      final versionRow = await validationDatabase
          .customSelect('PRAGMA user_version')
          .getSingle();
      final version = versionRow.read<int>('user_version');

      if (version != validationDatabase.schemaVersion) {
        throw FormatException(
          'Version de sauvegarde non prise en charge : $version.',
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
    final databaseFile = File(
      p.join(directory.path, 'smart_budget.sqlite'),
    );
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final rollbackFile = File(
      p.join(directory.path, 'smart_budget_before_restore_$timestamp.sqlite'),
    );

    var originalDatabaseMoved = false;

    try {
      if (!await databaseFile.exists()) {
        throw StateError('La base de données actuelle est introuvable.');
      }

      // Keep a consistent temporary copy so a failed replacement can roll back.
      final escapedRollbackPath = rollbackFile.path.replaceAll("'", "''");
      await database.customStatement(
        "VACUUM INTO '$escapedRollbackPath'",
      );

      if (!await rollbackFile.exists() || await rollbackFile.length() == 0) {
        throw StateError(
          'Impossible de créer la copie de sécurité avant restauration.',
        );
      }

      await database.close();

      final walFile = File('${databaseFile.path}-wal');
      final shmFile = File('${databaseFile.path}-shm');
      if (await walFile.exists()) await walFile.delete();
      if (await shmFile.exists()) await shmFile.delete();

      await databaseFile.delete();
      originalDatabaseMoved = true;

      await backup.file.rename(databaseFile.path);

      // The replacement is complete; the rollback copy is no longer needed.
      if (await rollbackFile.exists()) {
        await rollbackFile.delete();
      }
    } catch (_) {
      if (originalDatabaseMoved && await rollbackFile.exists()) {
        if (await databaseFile.exists()) {
          await databaseFile.delete();
        }
        await rollbackFile.rename(databaseFile.path);
      }
      rethrow;
    } finally {
      await discardPreparedBackup(backup);
    }
  }
}
