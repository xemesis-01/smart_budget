import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/core/database/services/backup_service.dart';
import 'package:smart_budget/core/database/services/wallet_service.dart';
import 'package:smart_budget/features/backup/backup_screen.dart';

import '../../support/flow_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;

  setUpAll(() => directory = useTemporaryDatabase());
  tearDownAll(() => directory.deleteSync(recursive: true));

  testWidgets('une copie automatique se restaure, un échec impose de relancer',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 4200);
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await WalletService(appDatabase)
          .createWallet(name: 'Espèces', type: 'Espèces', initialBalance: 100);
      await BackupService.createWeeklyBackupIfDue(database: appDatabase);
    });
    await tester.pumpWidget(const MaterialApp(home: BackupScreen()));
    await waitFor(tester, find.text('Restaurer cette copie'));

    await tapOn(tester, find.text('Restaurer cette copie'));
    await waitFor(tester, find.text('Remplacer les données actuelles ?'));

    // The checked copy disappears: replacing the database will fail.
    directory
        .listSync()
        .whereType<File>()
        .singleWhere((file) => file.path.contains('smart_budget_restore_'))
        .deleteSync();
    await tapOn(tester, find.text('Continuer'));
    await waitFor(tester, find.text('Restauration impossible'));
    expect(find.text('Fermer l’application'), findsOneWidget);

    // It cannot be dismissed: the database is closed.
    await tester.tapAt(const Offset(5, 5));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Restauration impossible'), findsOneWidget);
    expect(File('${directory.path}/smart_budget.sqlite').existsSync(), isTrue);
    await closeScreen(tester);
  });
}
