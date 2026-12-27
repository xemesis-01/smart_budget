import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/services/transaction_service.dart';
import '../../activities/presentation/transaction_tile.dart';

class WalletHistory extends StatefulWidget {
  final int walletId;

  const WalletHistory({super.key, required this.walletId});

  @override
  State<WalletHistory> createState() => _WalletHistoryState();
}

class _WalletHistoryState extends State<WalletHistory> {
  static const _previewCount = 5;

  late final _transactions =
      TransactionService(appDatabase).watchWalletTransactions(widget.walletId);
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Transaction>>(
      stream: _transactions,
      builder: (context, snapshot) {
        final items = snapshot.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              items == null || items.isEmpty
                  ? 'Historique'
                  : 'Historique (${items.length})',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.palette.text,
              ),
            ),
            const SizedBox(height: 10),
            if (snapshot.hasError)
              const Text('Impossible de charger l’historique.')
            else if (items == null)
              const Center(child: CircularProgressIndicator())
            else if (items.isEmpty)
              Text(
                'Aucune opération dans ce portefeuille.',
                style: TextStyle(color: context.palette.secondaryText),
              )
            else ...[
              for (final item in _showAll ? items : items.take(_previewCount))
                TransactionTile(key: ValueKey(item.id), transaction: item),
              if (items.length > _previewCount)
                Center(
                  child: TextButton(
                    onPressed: () => setState(() => _showAll = !_showAll),
                    child: Text(_showAll ? 'Réduire' : 'Voir tout l’historique'),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}
