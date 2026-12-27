import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/services/transaction_service.dart';
import '../../../shared/widgets/transaction_tile.dart';

class RecentTransactionsCard extends StatelessWidget {
  const RecentTransactionsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final transactionService = TransactionService(appDatabase);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: context.palette.border,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Transactions récentes',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: context.palette.text,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/activities'),
                child: Text(
                  'Voir tout',
                  style: TextStyle(
                    color: context.palette.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          StreamBuilder<List<Transaction>>(
            stream: transactionService.watchTransactions(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text('Impossible de charger les transactions.'),
                  ),
                );
              }

              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final transactions = snapshot.data!.take(3).toList();

              if (transactions.isEmpty) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 38,
                          color: context.palette.secondaryText,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Aucune transaction pour le moment',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.palette.text,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Vos dernières opérations apparaîtront ici.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.palette.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Column(
                children: transactions
                    .map((item) => TransactionTile(transaction: item))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
