import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/utils/transaction_types.dart';
import '../../../app/theme/app_palette.dart';
import 'activities_screen.dart';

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
      builder: (_) => ActivityDetailsSheet(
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
      child: ActivityTransactionTile(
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
