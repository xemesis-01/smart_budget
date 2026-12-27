import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/core/database/database_file.dart';
import 'package:smart_budget/core/database/services/backup_service.dart';
import 'package:smart_budget/core/database/services/wallet_service.dart';

import '../../support/flow_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory directory;
  late AppDatabase database;

  AppDatabase openDatabase() =>
      AppDatabase.forTesting(NativeDatabase(databaseFileIn(directory)));

  Future<void> addWallet(String name) => WalletService(database)
      .createWallet(name: name, type: 'Espèces', initialBalance: 100);

  Future<List<String>> walletNames() async {
    final wallets = await database.select(database.wallets).get();
    return [for (final wallet in wallets) wallet.name];
  }

  List<String> leftovers() => [
        for (final file in directory.listSync().whereType<File>())
          if (file.path.contains('restore')) file.path,
      ];

  setUp(() async {
    directory = useTemporaryDatabase();
    database = openDatabase();
    await addWallet('Avant');
  });

  tearDown(() async {
    await database.close();
    directory.deleteSync(recursive: true);
  });

  test('une copie hebdomadaire est listée puis restaurée', () async {
    expect(await BackupService.getWeeklyBackups(), isEmpty);
    await BackupService.createWeeklyBackupIfDue(database: database);
    await addWallet('Après');

    final backup = (await BackupService.getWeeklyBackups()).single;
    expect(
      DateTime.now().difference(backup.createdAt).inMinutes.abs(),
      lessThan(2),
    );
    await BackupService.restorePreparedBackup(
      database: database,
      backup: await BackupService.prepareWeeklyRestore(backup),
    );

    database = openDatabase();
    expect(await walletNames(), ['Avant']);
    expect(backup.file.existsSync(), isTrue);
    expect(leftovers(), isEmpty);
  });

  test('les copies sont listées de la plus récente à la plus ancienne',
      () async {
    final weekly = Directory('${directory.path}/weekly_backups')..createSync();
    for (final name in [
      'smart_budget_weekly_20261201_080000_000001.sqlite',
      'smart_budget_weekly_20261215_093015_000002.sqlite',
      'autre.sqlite',
    ]) {
      File('${weekly.path}/$name').writeAsStringSync('x');
    }
    File('${weekly.path}/smart_budget_weekly_20261222_080000_000003.sqlite')
        .createSync();

    final backups = await BackupService.getWeeklyBackups();
    expect(
      [for (final backup in backups) backup.createdAt],
      [DateTime(2026, 12, 15, 9, 30, 15), DateTime(2026, 12, 1, 8)],
    );
  });

  test('un échec après la fermeture garde les données et demande un redémarrage',
      () async {
    await expectLater(
      BackupService.restorePreparedBackup(
        database: database,
        backup: PreparedBackup(file: File('${directory.path}/absent.sqlite')),
      ),
      throwsA(isA<RestartRequiredException>()),
    );

    database = openDatabase();
    expect(await walletNames(), ['Avant']);
    expect(leftovers(), isEmpty);
  });

  test('une restauration interrompue est annulée au démarrage', () async {
    await database.close();
    await databaseFileIn(directory).rename(newRollbackFileIn(directory).path);

    // The real opening of the app, not the test one.
    database = AppDatabase();
    expect(await walletNames(), ['Avant']);
    expect(leftovers(), isEmpty);
  });

  test('une base présente n’est jamais remplacée au démarrage', () async {
    await database.close();
    final rollback = newRollbackFileIn(directory)..writeAsStringSync('ancien');

    await recoverInterruptedRestore(directory);

    database = openDatabase();
    expect(await walletNames(), ['Avant']);
    expect(rollback.existsSync(), isTrue);
  });
}
