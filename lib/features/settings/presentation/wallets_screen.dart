import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/wallet_service.dart';
import 'add_wallet_screen.dart';
import 'wallet_detail_screen.dart';
import '../../../app/theme/app_palette.dart';

class WalletsScreen extends StatefulWidget {
  const WalletsScreen({super.key});

  @override
  State<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends State<WalletsScreen> {
  late final WalletService walletService;
  late final Stream<List<WalletBalance>> walletStream;

  @override
  void initState() {
    super.initState();
    walletService = WalletService(appDatabase);
    walletStream = walletService.watchWalletsWithBalances();
  }

  String formatFcfa(int amount) {
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    final sign = amount < 0 ? '-' : '';
    return '$sign${buffer.toString()} FCFA';
  }

  void openAddWalletScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddWalletScreen()),
    );
  }

  Future<void> _openWallet(WalletBalance wallet) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WalletDetailScreen(wallet: wallet),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          'Mes portefeuilles',
          style: TextStyle(fontWeight: FontWeight.w700, color: context.palette.text),
        ),
        backgroundColor: context.palette.background,
        elevation: 0,
      ),
      body: StreamBuilder<List<WalletBalance>>(
        stream: walletStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: context.palette.accent));
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Impossible de charger les portefeuilles.',
                    textAlign: TextAlign.center, style: TextStyle(color: context.palette.alert)),
              ),
            );
          }

          final wallets = snapshot.data ?? [];
          final totalBalance = wallets.fold<int>(0, (total, wallet) => total + wallet.balance);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF1E3A8A)]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Solde total', style: TextStyle(color: Colors.white70, fontSize: 14)),
                      const SizedBox(height: 12),
                      Text(formatFcfa(totalBalance),
                          style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      const Text('Tous vos portefeuilles réunis',
                          style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Mes portefeuilles',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: context.palette.text)),
                    IconButton(
                      onPressed: openAddWalletScreen,
                      icon: Icon(Icons.add_circle_outline, color: context.palette.accent, size: 28),
                      tooltip: 'Ajouter un portefeuille',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (wallets.isEmpty)
                  _buildEmptyState()
                else ...[
                  ...wallets.map(
                    (wallet) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _WalletCard(
                        wallet: wallet,
                        balance: formatFcfa(wallet.balance),
                        onTap: () => _openWallet(wallet),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: openAddWalletScreen,
                      icon: const Icon(Icons.add),
                      label: const Text('Ajouter un portefeuille'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.palette.accent,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        side: BorderSide(color: context.palette.accent),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: context.palette.infoSurface, shape: BoxShape.circle),
            child: Icon(Icons.account_balance_wallet_outlined, color: context.palette.accent, size: 30),
          ),
          const SizedBox(height: 16),
          Text('Aucun portefeuille',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: context.palette.text)),
          const SizedBox(height: 8),
          Text(
            'Créez votre premier portefeuille pour commencer à organiser votre argent.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, height: 1.5, color: context.palette.secondaryText),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: openAddWalletScreen,
              icon: const Icon(Icons.add),
              label: const Text('Créer un portefeuille'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletCard extends StatelessWidget {
  final WalletBalance wallet;
  final String balance;
  final VoidCallback onTap;

  const _WalletCard({required this.wallet, required this.balance, required this.onTap});

  IconData get walletIcon {
    switch (wallet.type) {
      case 'Espèces':
        return Icons.payments_outlined;
      case 'Banque':
        return Icons.account_balance_outlined;
      case 'Mobile Money':
        return Icons.phone_android;
      default:
        return Icons.account_balance_wallet_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.palette.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.palette.border),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: context.palette.infoSurface, shape: BoxShape.circle),
                child: Icon(walletIcon, color: context.palette.accent, size: 25),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(wallet.name,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: context.palette.text)),
                    const SizedBox(height: 5),
                    Text(wallet.type, style: TextStyle(fontSize: 12, color: context.palette.secondaryText)),
                    const SizedBox(height: 8),
                    Text(balance,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: context.palette.accent)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: context.palette.mutedText),
            ],
          ),
        ),
      ),
    );
  }
}
