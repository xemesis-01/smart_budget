import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/features/activities/presentation/transaction_tile.dart';

void main() {
  testWidgets('le signe affiché suit l’effet sur le portefeuille',
      (tester) async {
    final types = {
      'initial_balance': '+',
      'debt_repayment_reversal_in': '+',
      'savings_transfer_in': '+',
      'loan_repayment_in': '+',
      'income': '+',
      'expense': '-',
      'savings_transfer_out': '-',
      'debt_repayment_out': '-',
      'loan_repayment_reversal_out': '-',
    };
    for (final MapEntry(key: type, value: sign) in types.entries) {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: TransactionTile(
            transaction: Transaction(
              id: 1,
              walletId: 1,
              amount: 1200,
              type: type,
              date: DateTime(2026, 1, 5),
            ),
          ),
        ),
      ));
      expect(find.text('${sign}1 200 FCFA'), findsOneWidget, reason: type);
      expect(find.textContaining('_'), findsNothing, reason: type);
    }
  });
}
