import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/core/database/services/backup_service.dart';
import 'package:smart_budget/core/database/services/debt_loan_service.dart';
import 'package:smart_budget/core/database/services/expense_category_service.dart';
import 'package:smart_budget/core/database/services/savings_service.dart';
import 'package:smart_budget/core/database/services/transaction_service.dart';
import 'package:smart_budget/core/database/services/wallet_service.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('Base ouverte', () {
    late AppDatabase database;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() => database.close());

    test('supprimer un objectif supprime ses mouvements d’épargne', () async {
      final service = SavingsService(database);
      final goalId = await service.createGoal(name: 'Moto', targetAmount: 100);
      await service.deposit(goalId: goalId, amount: 50);

      await service.deleteGoal(goalId);

      expect(await database.select(database.savingsTransactions).get(), isEmpty);
      expect(await service.getTotalSaved(), 0);
    });

    test('un versement tient compte des remboursements déjà payés', () async {
      final wallets = WalletService(database);
      final walletId = await wallets.createWallet(
        name: 'Espèces',
        type: 'Espèces',
        initialBalance: 1000,
      );
      final debts = DebtLoanService(database);
      final dossierId = await debts.createDossier(
        personName: 'Amadou',
        type: 'debt',
        initialAmount: 900,
      );
      await debts.addRepayment(
        dossierId: dossierId,
        amount: 900,
        walletId: walletId,
      );
      final savings = SavingsService(database);
      final goalId = await savings.createGoal(name: 'Moto', targetAmount: 1000);

      await expectLater(
        savings.deposit(goalId: goalId, amount: 101, walletId: walletId),
        throwsStateError,
      );
      expect(await wallets.getBalance(walletId), 100);

      await savings.deposit(goalId: goalId, amount: 100, walletId: walletId);
      expect(await wallets.getBalance(walletId), 0);
      expect(
        (await wallets.watchWalletsWithBalances().first).single.balance,
        0,
      );
    });

    test('supprimer une catégorie conserve son nom dans l’historique', () async {
      final walletId = await WalletService(database).createWallet(
        name: 'Espèces',
        type: 'Espèces',
        initialBalance: 0,
      );
      final categories = ExpenseCategoryService(database);
      final categoryId = await categories.addCategory('Animaux');
      await TransactionService(database).addExpense(
        walletId: walletId,
        amount: 500,
        category: 'Animaux',
      );

      await categories.deleteCategory(categoryId);

      final expense = await database.select(database.transactions).getSingle();
      expect(expense.category, 'Animaux');
      final remaining = await database.select(database.expenseCategories).get();
      expect(remaining.map((item) => item.name), isNot(contains('Animaux')));
    });
  });

  group('Sauvegardes', () {
    late Directory directory;
    late File file;

    setUp(() {
      directory = Directory.systemTemp.createTempSync('smart_budget_test');
      file = File('${directory.path}/backup.sqlite');
    });

    tearDown(() => directory.deleteSync(recursive: true));

    const undoSchema7 = [
      'ALTER TABLE expense_categories DROP COLUMN monthly_limit',
      'DROP TABLE app_settings',
    ];

    /// Creates a backup with one wallet, then applies [statements] to it.
    Future<void> createBackup(List<String> statements) async {
      final database = AppDatabase.forTesting(NativeDatabase(file));
      await WalletService(database).createWallet(
        name: 'Espèces',
        type: 'Espèces',
        initialBalance: 1000,
      );
      await database.customStatement('PRAGMA foreign_keys = OFF');
      for (final statement in statements) {
        await database.customStatement(statement);
      }
      await database.close();
    }

    Future<void> expectUsable() async {
      final database = AppDatabase.forTesting(NativeDatabase(file));
      final wallets =
          await WalletService(database).watchWalletsWithBalances().first;
      expect(wallets.single.balance, 1000);
      expect(await SavingsService(database).getTotalSaved(), 0);
      await SavingsService(database).createGoal(name: 'Moto', targetAmount: 10);
      expect(await SavingsService(database).getGoals(), hasLength(1));
      await database.close();
    }

    test('une sauvegarde avec des mouvements orphelins est réparée', () async {
      await createBackup([
        "INSERT INTO savings_transactions (goal_id, amount, type) "
            "VALUES (99, 50, 'deposit')",
      ]);

      await BackupService.validateAndUpgradeDatabase(file);

      await expectUsable();
    });

    test('une sauvegarde du schéma 6 est migrée', () async {
      await createBackup([...undoSchema7, 'PRAGMA user_version = 6']);

      await BackupService.validateAndUpgradeDatabase(file);

      await expectUsable();
    });

    test('une sauvegarde du schéma 5 est migrée', () async {
      await createBackup([
        'ALTER TABLE savings_goals DROP COLUMN closed_at',
        ...undoSchema7,
        'PRAGMA user_version = 5',
      ]);

      await BackupService.validateAndUpgradeDatabase(file);

      await expectUsable();
    });

    test('une sauvegarde du schéma 1 est migrée', () async {
      await createBackup([
        'DROP TABLE debt_loan_repayments',
        'DROP TABLE debts_loans',
        'DROP TABLE savings_transactions',
        'DROP TABLE savings_goals',
        'DROP TABLE monthly_budgets',
        'DROP TABLE expense_categories',
        'DROP TABLE app_settings',
        'ALTER TABLE transactions DROP COLUMN category',
        'PRAGMA user_version = 1',
      ]);

      await BackupService.validateAndUpgradeDatabase(file);

      await expectUsable();
    });

    test('une sauvegarde plus récente que l’application est refusée', () async {
      await createBackup(['PRAGMA user_version = 999']);

      await expectLater(
        BackupService.validateAndUpgradeDatabase(file),
        throwsFormatException,
      );
    });

    test('un fichier qui n’est pas une base SQLite est refusé', () async {
      file.writeAsStringSync('bonjour' * 50);

      await expectLater(
        BackupService.validateAndUpgradeDatabase(file),
        throwsFormatException,
      );
    });

    test('une relation invalide non réparable est refusée', () async {
      await createBackup([
        "INSERT INTO transactions (wallet_id, amount, type) "
            "VALUES (99, 50, 'income')",
      ]);

      await expectLater(
        BackupService.validateAndUpgradeDatabase(file),
        throwsFormatException,
      );
    });
  });
}
