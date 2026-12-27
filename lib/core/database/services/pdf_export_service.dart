import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../utils/transaction_types.dart';
import '../app_database.dart';

class PdfExportService {
  static Future<Uint8List> buildTransactionsReport(
    AppDatabase database,
  ) async {
    final transactions = await (database.select(database.transactions)
          ..orderBy([
            (transaction) => OrderingTerm.desc(transaction.date),
            (transaction) => OrderingTerm.desc(transaction.id),
          ]))
        .get();
    final wallets = await database.select(database.wallets).get();
    final walletNames = {for (final wallet in wallets) wallet.id: wallet.name};

    final incomes = transactions
        .where((transaction) => transaction.type == 'income')
        .fold<int>(0, (total, item) => total + item.amount);
    final expenses = transactions
        .where((transaction) => transaction.type == 'expense')
        .fold<int>(0, (total, item) => total + item.amount);
    final now = DateTime.now();

    // The built-in PDF fonts lack characters such as « ’ », « — » and « • ».
    final document = pw.Document(
      theme: pw.ThemeData.withFont(
        base: pw.Font.ttf(
          await rootBundle.load('assets/fonts/Inter-Regular.ttf'),
        ),
        bold: pw.Font.ttf(
          await rootBundle.load('assets/fonts/Inter-Bold.ttf'),
        ),
      ),
      title: 'Rapport financier Smart Budget',
      author: 'Smart Budget',
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        maxPages: 1000,
        header: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(bottom: 12),
          child: pw.Text(
            'SMART BUDGET',
            style: pw.TextStyle(
              color: PdfColors.blue700,
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 12),
          child: pw.Text(
            'Page ${context.pageNumber} / ${context.pagesCount}',
            style: const pw.TextStyle(
              color: PdfColors.grey600,
              fontSize: 8,
            ),
          ),
        ),
        build: (context) => [
          pw.Text(
            'Rapport financier',
            style: pw.TextStyle(
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue900,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            'Généré le ${_formatDateTime(now)}',
            style: const pw.TextStyle(
              fontSize: 9,
              color: PdfColors.grey700,
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Row(
            children: [
              _summaryCard('Revenus', incomes, PdfColors.green700),
              pw.SizedBox(width: 12),
              _summaryCard('Dépenses', expenses, PdfColors.red700),
              pw.SizedBox(width: 12),
              _summaryCard(
                'Différence revenus - dépenses',
                incomes - expenses,
                PdfColors.blue700,
              ),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Historique des opérations (${transactions.length})',
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          if (transactions.isEmpty)
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              child: pw.Text('Aucune opération enregistrée.'),
            )
          else
            pw.Table(
              border: pw.TableBorder.all(
                color: PdfColors.grey300,
                width: 0.5,
              ),
              columnWidths: {
                0: const pw.FixedColumnWidth(62),
                1: const pw.FixedColumnWidth(72),
                2: const pw.FlexColumnWidth(2.2),
                3: const pw.FlexColumnWidth(1.4),
                4: const pw.FixedColumnWidth(95),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    color: PdfColors.blue50,
                  ),
                  children: [
                    'Date',
                    'Type',
                    'Description / catégorie',
                    'Portefeuille',
                    'Montant (FCFA)',
                  ].map(_headerCell).toList(),
                ),
                ...transactions.map((transaction) {
                  final type = transactionTypeLabel(transaction.type);
                  final detail = [
                    if ((transaction.description ?? '').trim().isNotEmpty)
                      transaction.description!.trim(),
                    if ((transaction.category ?? '').trim().isNotEmpty)
                      transaction.category!.trim(),
                  ].join(' • ');
                  return pw.TableRow(
                    children: [
                      _bodyCell(_formatDate(transaction.date)),
                      _bodyCell(type),
                      _bodyCell(detail.isEmpty ? '—' : detail),
                      _bodyCell(walletNames[transaction.walletId] ?? '—'),
                      _bodyCell(
                        _formatAmount(transaction.amount),
                        align: pw.TextAlign.right,
                      ),
                    ],
                  );
                }),
              ],
            ),
        ],
      ),
    );

    return document.save();
  }

  static pw.Widget _summaryCard(
    String label,
    int amount,
    PdfColor color,
  ) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          borderRadius: pw.BorderRadius.circular(8),
          border: pw.Border.all(color: PdfColors.grey300),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: const pw.TextStyle(
                fontSize: 8,
                color: PdfColors.grey700,
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Text(
              '${_formatAmount(amount)} FCFA',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _headerCell(String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        value,
        style: pw.TextStyle(
          fontSize: 8,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.blue900,
        ),
      ),
    );
  }

  static pw.Widget _bodyCell(
    String value, {
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        value,
        textAlign: align,
        style: const pw.TextStyle(fontSize: 7),
      ),
    );
  }

  static String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  static String _formatDateTime(DateTime date) =>
      '${_formatDate(date)} à '
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';

  static String _formatAmount(int amount) {
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return amount < 0 ? '-${buffer.toString()}' : buffer.toString();
  }
}
