import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/core/database/services/debt_loan_service.dart';
import 'package:smart_budget/core/security/pin_service.dart';
import 'package:smart_budget/features/debts_loans/presentation/debt_loan_filter.dart';
import 'package:smart_budget/features/debts_loans/presentation/debt_loans_screen.dart';

/// Real PIN logic with a cheap hash, so the flow stays quick to run.
class _FastCryptography extends DartCryptography {
  _FastCryptography() : super();

  @override
  Pbkdf2 pbkdf2({
    required MacAlgorithm macAlgorithm,
    required int iterations,
    required int bits,
  }) =>
      super.pbkdf2(macAlgorithm: macAlgorithm, iterations: 1, bits: bits);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final service = DebtLoanService(appDatabase);
  late Directory directory;

  setUpAll(() async {
    Cryptography.instance = _FastCryptography();
    directory = Directory.systemTemp.createTempSync('smart_budget_flow');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => directory.path,
    );
    FlutterSecureStorage.setMockInitialValues({});
    await PinService().savePin('1234');
  });

  tearDownAll(() async {
    await appDatabase.close();
    directory.deleteSync(recursive: true);
  });

  /// Lets the background database answer until [finder] matches.
  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 300 && finder.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsWidgets);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> enterPin(WidgetTester tester) async {
    await waitFor(tester, find.textContaining('Saisissez votre code PIN'));
    for (final digit in ['1', '2', '3', '4']) {
      await tapOn(tester, find.text(digit));
    }
  }

  testWidgets('recherche, annulation, abandon, archives et suppression',
      (tester) async {
    await tester.runAsync(() async {
      final id = await service.createDossier(
        personName: 'Aïssata',
        type: 'debt',
        initialAmount: 5000,
      );
      await service.addRepayment(dossierId: id, amount: 2000);
      await service.createDossier(
        personName: 'Moussa',
        type: 'debt',
        initialAmount: 700,
      );
    });

    await tester.pumpWidget(const MaterialApp(home: DebtLoansScreen()));
    await waitFor(tester, find.text('Moussa'));

    await tester.enterText(find.byType(TextField), 'aissata');
    await tester.pump();
    expect(find.text('Aïssata'), findsOneWidget);
    expect(find.text('Moussa'), findsNothing);

    // Annuler le remboursement.
    await tapOn(tester, find.text('Aïssata'));
    await waitFor(tester, find.byTooltip('Annuler ce remboursement'));
    await tapOn(tester, find.byTooltip('Annuler ce remboursement'));
    await tapOn(tester, find.text('Continuer'));
    await enterPin(tester);
    await waitFor(tester, find.text('Annulé'));
    expect(find.text('5 000 FCFA'), findsOneWidget);

    // Abandonner le solde : le motif est obligatoire.
    await tapOn(tester, find.byTooltip('Actions du dossier'));
    await tapOn(tester, find.text('Abandonner le solde'));
    await tapOn(tester, find.text('Continuer'));
    expect(find.text('Le motif est obligatoire.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Accord amiable');
    await tapOn(tester, find.text('Continuer'));
    await enterPin(tester);
    await waitFor(tester, find.text('Abandonné'));
    expect(find.text('Accord amiable'), findsOneWidget);
    expect(find.text('Enregistrer un remboursement'), findsNothing);

    // Le dossier quitte les actifs et rejoint les archives.
    await tester.pageBack();
    await waitFor(tester, find.textContaining('Aucun dossier ne correspond'));
    await tapOn(tester, find.text('Archives'));
    expect(find.text('Aïssata'), findsOneWidget);

    // Un dossier archivé peut être supprimé mais plus modifié.
    await tapOn(tester, find.text('Aïssata'));
    await waitFor(tester, find.text('Accord amiable'));
    await tapOn(tester, find.byTooltip('Actions du dossier'));
    expect(find.text('Modifier le dossier'), findsNothing);
    await tapOn(tester, find.text('Supprimer le dossier'));
    await tapOn(tester, find.text('Continuer'));
    await enterPin(tester);
    await waitFor(tester, find.text('Mes dettes'));

    final remaining = await tester.runAsync(service.getDossiers);
    expect(remaining!.map((item) => item.personName), ['Moussa']);
  });

  testWidgets('modifier un dossier depuis son détail', (tester) async {
    // Tall enough to build the whole form, whose list is lazy.
    tester.view.physicalSize = const Size(1200, 3600);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaterialApp(home: DebtLoansScreen()));
    await waitFor(tester, find.text('Moussa'));
    await tapOn(tester, find.text('Moussa'));
    await waitFor(tester, find.text('Historique des remboursements'));
    await tapOn(tester, find.byTooltip('Actions du dossier'));
    await tapOn(tester, find.text('Modifier le dossier'));
    await tester.enterText(find.widgetWithText(TextFormField, '700'), '900');
    await tapOn(tester, find.text('Enregistrer les modifications'));
    await waitFor(tester, find.text('Initial : 900 FCFA'));
  });

  test('chaque filtre retient les bons statuts', () {
    DebtLoanRecord record(String name, {int left = 10, int abandoned = 0,
        DateTime? due}) =>
        DebtLoanRecord(
          id: 1,
          personName: name,
          type: 'debt',
          initialAmount: 10,
          repaidAmount: 10 - left - abandoned,
          abandonedAmount: abandoned,
          remainingAmount: left,
          description: null,
          createdAt: DateTime(2020),
          dueDate: due,
          closedAt: abandoned > 0 ? DateTime(2021) : null,
          abandonmentReason: null,
        );
    final records = [
      record('cours'),
      record('retard', due: DateTime(2020)),
      record('fini', left: 0),
      record('abandon', left: 0, abandoned: 10),
    ];
    List<String> names(DebtLoanFilter filter) =>
        filterDossiers(records, filter: filter)
            .map((item) => item.personName)
            .toList();

    expect(names(DebtLoanFilter.active), ['cours', 'retard']);
    expect(names(DebtLoanFilter.inProgress), ['cours']);
    expect(names(DebtLoanFilter.overdue), ['retard']);
    expect(names(DebtLoanFilter.archived), ['fini', 'abandon']);
    expect(names(DebtLoanFilter.completed), ['fini']);
    expect(names(DebtLoanFilter.abandoned), ['abandon']);
  });
}
