import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/services/wallet_service.dart';
import '../../../core/utils/money_format.dart';

/// Total of all wallets, with a button to hide the amount.
class GlobalBalanceCard extends StatefulWidget {
  const GlobalBalanceCard({super.key});

  @override
  State<GlobalBalanceCard> createState() => _GlobalBalanceCardState();
}

class _GlobalBalanceCardState extends State<GlobalBalanceCard> {
  bool _isBalanceVisible = true;
  late final WalletService _walletService = WalletService(appDatabase);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.primary,
            AppColors.darkBlue,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Solde global',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    _isBalanceVisible = !_isBalanceVisible;
                  });
                },
                icon: Icon(
                  _isBalanceVisible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<WalletBalance>>(
            stream: _walletService.watchWalletsWithBalances(),
            builder: (context, snapshot) {
              final totalBalance = (snapshot.data ?? const <WalletBalance>[])
                  .fold<int>(0, (total, wallet) => total + wallet.balance);

              return Text(
                _isBalanceVisible
                    ? (snapshot.hasError
                        ? 'Indisponible'
                        : formatFcfa(totalBalance))
                    : '••••••••',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          InkWell(
            onTap: () => context.push('/wallets'),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: Colors.white70,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Tous les portefeuilles',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: Colors.white70,
                    size: 12,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
