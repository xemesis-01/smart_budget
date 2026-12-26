import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show OrderingTerm;

import '../../utils/transaction_types.dart';
import '../../utils/xlsx_writer.dart';
import '../app_database.dart';
import 'wallet_service.dart';

/// Builds the CSV and Excel exports, locally, from the recorded operations.
class DataExportService {
  final AppDatabase database;

  DataExportService(this.database);

  static const _headers = [
    'Date',
    'Type',
    'Catégorie',
    'Description',
    'Portefeuille',
    'Montant (FCFA)',
  ];

  /// Semicolons, CRLF and a byte order mark: a French Excel opens the file
  /// in columns with its accents. Outgoing amounts are negative.
  Future<Uint8List> buildCsv() async {
    final rows = _transactionRows(
      await _transactions(),
      await _wallets(),
    );
    final buffer = StringBuffer('\uFEFF${_headers.map(_csvCell).join(';')}\r\n');
    for (final row in rows) {
      buffer.write('${row.map(_csvCell).join(';')}\r\n');
    }
    return utf8.encode(buffer.toString());
  }

  Future<Uint8List> buildWorkbook() async {
    final transactions = await _transactions();
    final wallets = await _wallets();

    final categories = <String, (int count, int total)>{};
    for (final item in transactions.where((item) => item.type == 'expense')) {
      final name = item.category?.trim() ?? '';
      final key = name.isEmpty ? 'Non catégorisées' : name;
      final (count, total) = categories[key] ?? (0, 0);
      categories[key] = (count + 1, total + item.amount);
    }
    final sortedCategories = categories.entries.toList()
      ..sort((a, b) => b.value.$2.compareTo(a.value.$2));

    return buildXlsx([
      XlsxSheet(
        name: 'Transactions',
        headers: _headers,
        rows: _transactionRows(transactions, wallets),
        widths: const [12, 38, 20, 40, 24, 16],
      ),
      XlsxSheet(
        name: 'Portefeuilles',
        headers: const ['Nom', 'Type', 'Créé le', 'Solde (FCFA)'],
        rows: [
          for (final wallet in wallets)
            [wallet.name, wallet.type, wallet.createdAt, wallet.balance],
        ],
        widths: const [28, 20, 12, 16],
      ),
      XlsxSheet(
        name: 'Dépenses par catégorie',
        headers: const ['Catégorie', 'Nombre', 'Total (FCFA)'],
        rows: [
          for (final entry in sortedCategories)
            [entry.key, entry.value.$1, entry.value.$2],
        ],
        widths: const [28, 10, 16],
      ),
    ]);
  }

  Future<List<Transaction>> _transactions() =>
      (database.select(database.transactions)
            ..orderBy([
              (item) => OrderingTerm.desc(item.date),
              (item) => OrderingTerm.desc(item.id),
            ]))
          .get();

  Future<List<WalletBalance>> _wallets() =>
      WalletService(database).watchWalletsWithBalances().first;

  List<List<Object?>> _transactionRows(
    List<Transaction> transactions,
    List<WalletBalance> wallets,
  ) {
    final names = {for (final wallet in wallets) wallet.id: wallet.name};
    return [
      for (final item in transactions)
        [
          item.date,
          transactionTypeLabel(item.type),
          item.category,
          item.description,
          names[item.walletId],
          signedTransactionAmount(item.type, item.amount),
        ],
    ];
  }

  static String _csvCell(Object? value) {
    if (value == null) return '';
    if (value is int) return '$value';
    if (value is DateTime) {
      return '${value.day.toString().padLeft(2, '0')}/'
          '${value.month.toString().padLeft(2, '0')}/${value.year}';
    }
    var text = '$value';
    // A spreadsheet would run a text starting with these as a formula.
    if (text.startsWith(RegExp(r'[=+\-@\t\r]'))) text = "'$text";
    return text.contains(RegExp(r'[;"\r\n]'))
        ? '"${text.replaceAll('"', '""')}"'
        : text;
  }
}
