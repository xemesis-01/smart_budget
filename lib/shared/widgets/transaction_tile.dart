import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/money_format.dart';
import '../../core/utils/transaction_types.dart';
import '../../app/theme/app_palette.dart';
import 'transaction_details_sheet.dart';

/// One recorded operation, with its details on tap. Its sign is the effect
/// on the wallet, whatever the type of operation.
class TransactionTile extends StatelessWidget {
  final Transaction transaction;

  const TransactionTile({super.key, required this.transaction});

  bool get _isIncoming =>
      signedTransactionAmount(transaction.type, transaction.amount) >= 0;

  String get _amount => formatFcfa(transaction.amount).replaceAll(' FCFA', '');

  String get _title {
    final description = transaction.description?.trim() ?? '';
    return description.isEmpty
        ? transactionTypeLabel(transaction.type)
        : description;
  }

  String get _category {
    final label = transactionTypeLabel(transaction.type);
    final category = transaction.category?.trim() ?? '';
    return category.isEmpty ? label : '$label • $category';
  }

  Future<void> _showDetails(BuildContext context) async {
    final wallet = await (appDatabase.select(appDatabase.wallets)
          ..where((item) => item.id.equals(transaction.walletId)))
        .getSingleOrNull();
    if (!context.mounted) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => TransactionDetailsSheet(
        title: _title,
        category: _category,
        date: formatDate(transaction.date),
        amount: _amount,
        isIncome: _isIncoming,
        walletName: wallet?.name ?? 'Portefeuille introuvable',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _TransactionTileLayout(
        icon:
            _isIncoming ? Icons.south_west_rounded : Icons.north_east_rounded,
        title: _title,
        category: _category,
        date: formatDate(transaction.date),
        amount: _amount,
        isIncome: _isIncoming,
        onTap: () => _showDetails(context),
      ),
    );
  }
}

class _TransactionTileLayout extends StatelessWidget {
  final IconData icon;
  final String title;
  final String category;
  final String date;
  final String amount;
  final bool isIncome;
  final VoidCallback onTap;

  const _TransactionTileLayout({
    required this.icon,
    required this.title,
    required this.category,
    required this.date,
    required this.amount,
    required this.isIncome,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isIncome
        ? context.palette.positive
        : context.palette.alert;

    return Material(
      color: context.palette.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.palette.border),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.palette.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      category,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.palette.secondaryText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      date,
                      style: TextStyle(
                        fontSize: 11,
                        color: context.palette.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${isIncome ? '+' : '-'}$amount FCFA',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
