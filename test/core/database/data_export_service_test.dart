import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/core/database/services/data_export_service.dart';
import 'package:smart_budget/core/database/services/debt_loan_service.dart';
import 'package:smart_budget/core/database/services/pdf_export_service.dart';
import 'package:smart_budget/core/database/services/savings_service.dart';
import 'package:smart_budget/core/database/services/transaction_service.dart';
import 'package:smart_budget/core/database/services/wallet_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase database;
  late DataExportService service;
  late int walletId;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    service = DataExportService(database);
    walletId = await WalletService(database)
        .createWallet(name: 'Caisse', type: 'Espèces', initialBalance: 10000);
  });

  tearDown(() => database.close());

  /// Records one operation of every existing type.
  Future<void> recordEveryType() async {
    final transactions = TransactionService(database);
    await transactions.addIncome(walletId: walletId, amount: 5000);
    await transactions.addExpense(
      walletId: walletId,
      amount: 1200,
      category: 'Santé',
      description: 'Pharmacie ; "garde" <24h> & l’été',
      date: DateTime(2026, 1, 5, 23, 30),
    );
    final savings = SavingsService(database);
    final goalId = await savings.createGoal(name: 'Moto', targetAmount: 9000);
    await savings.deposit(goalId: goalId, amount: 700, walletId: walletId);
    await savings.withdraw(goalId: goalId, amount: 300, walletId: walletId);
    final debts = DebtLoanService(database);
    for (final type in ['debt', 'loan']) {
      final id = await debts.createDossier(
        personName: 'Amadou',
        type: type,
        initialAmount: 900,
      );
      await debts.addRepayment(dossierId: id, amount: 400, walletId: walletId);
      await debts.addRepayment(dossierId: id, amount: 50, walletId: walletId);
      await debts
          .cancelRepayment((await debts.getRepayments(id)).first.id);
    }
  }

  Future<List<String>> csvLines() async {
    final bytes = await service.buildCsv();
    expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
    return const LineSplitter().convert(utf8.decode(bytes.skip(3).toList()));
  }

  test('le total des montants du CSV égale le solde du portefeuille', () async {
    await recordEveryType();

    final lines = await csvLines();
    expect(
      lines.first,
      'Date;Type;Catégorie;Description;Portefeuille;Montant (FCFA)',
    );
    final total = lines
        .skip(1)
        .fold<int>(0, (sum, line) => sum + int.parse(line.split(';').last));
    expect(total, await WalletService(database).getBalance(walletId));
    expect(lines.join(), isNot(contains('_')), reason: 'type non traduit');
  });

  test('le CSV protège les séparateurs, guillemets et formules', () async {
    await TransactionService(database).addExpense(
      walletId: walletId,
      amount: 1200,
      category: 'Santé',
      description: 'Pharmacie ; "garde"',
      date: DateTime(2026, 1, 5, 23, 30),
    );
    await TransactionService(database).addIncome(
      walletId: walletId,
      amount: 10,
      description: '=1+1',
      date: DateTime(2026, 1, 4),
    );

    final lines = await csvLines();
    expect(
      lines,
      contains('05/01/2026;Dépense;Santé;"Pharmacie ; ""garde""";Caisse;-1200'),
    );
    expect(lines, contains("04/01/2026;Revenu;;'=1+1;Caisse;10"));
  });

  test('le classeur contient les trois feuilles et de vrais nombres', () async {
    await recordEveryType();

    final archive = ZipDecoder().decodeBytes(await service.buildWorkbook());
    String read(String path) => utf8.decode(archive.findFile(path)!.content);

    final workbook = read('xl/workbook.xml');
    for (final name in ['Transactions', 'Portefeuilles', 'Dépenses par catégorie']) {
      expect(workbook, contains('name="$name"'));
    }
    final transactions = read('xl/worksheets/sheet1.xml');
    // 05/01/2026 à 23 h 30 reste le 5 janvier.
    expect(transactions, contains('s="3"><v>46027</v>'));
    expect(transactions, contains('s="2"><v>-1200</v>'));
    expect(transactions, contains('&lt;24h&gt; &amp; l’été'));
    final balance = await WalletService(database).getBalance(walletId);
    expect(read('xl/worksheets/sheet2.xml'), contains('<v>$balance</v>'));
    expect(read('xl/worksheets/sheet3.xml'), contains('Santé'));
  });

  test('les exports fonctionnent sans aucune opération', () async {
    await database.delete(database.transactions).go();
    expect(await csvLines(), hasLength(1));
    expect(await service.buildWorkbook(), isNotEmpty);
    expect(await PdfExportService.buildTransactionsReport(database), isNotEmpty);
  });
}
