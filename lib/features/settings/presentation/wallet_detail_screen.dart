import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/wallet_service.dart';
import '../../../core/security/pin_service.dart';
import 'lock_screen.dart';
import 'edit_wallet_screen.dart';
import 'wallet_history.dart';
import '../../../app/theme/app_palette.dart';

class WalletDetailScreen extends StatefulWidget {
  final WalletBalance wallet;

  const WalletDetailScreen({super.key, required this.wallet});

  @override
  State<WalletDetailScreen> createState() => _WalletDetailScreenState();
}

class _WalletDetailScreenState extends State<WalletDetailScreen> {
  final WalletService _walletService = WalletService(appDatabase);
  final PinService _pinService = PinService();
  bool _deleting = false;

  String _money(int amount) {
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return '${amount < 0 ? '-' : ''}${buffer.toString()} FCFA';
  }

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  IconData get _walletIcon {
    switch (widget.wallet.type) {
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


  Future<void> _editWallet() async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EditWalletScreen(wallet: widget.wallet)),
    );
    if (updated == true && mounted) Navigator.of(context).pop();
  }

  Future<void> _deleteWallet() async {
    if (_deleting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded, color: context.palette.alert, size: 32),
        title: const Text('Supprimer ce portefeuille ?'),
        content: Text(
          'Le portefeuille « ${widget.wallet.name} » sera supprimé. '
          'Cette action est définitive. Un portefeuille ayant des opérations ne pourra pas être supprimé.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: context.palette.alert),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Continuer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final hasPin = await _pinService.hasPin();
    if (!mounted) return;
    if (!hasPin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun code PIN n’est configuré. Configurez un PIN avant de supprimer un portefeuille.')),
      );
      return;
    }

    final pinValidated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (pinContext) => LockScreen(
          onUnlocked: () => Navigator.of(pinContext).pop(true),
        ),
      ),
    );
    if (pinValidated != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await _walletService.deleteWallet(widget.wallet.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Portefeuille supprimé.')),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      final message = error is StateError
          ? error.message
          : 'Impossible de supprimer ce portefeuille.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Widget _property(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Icon(icon, color: context.palette.secondaryText, size: 21),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: TextStyle(color: context.palette.secondaryText, fontSize: 13))),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value, textAlign: TextAlign.end,
                style: TextStyle(color: context.palette.text, fontWeight: FontWeight.w600, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wallet = widget.wallet;
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: const Text('Détail du portefeuille', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: context.palette.background,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF1E3A8A)]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Icon(_walletIcon, color: Colors.white, size: 42),
                const SizedBox(height: 14),
                Text(wallet.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(_money(wallet.balance),
                    style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Propriétés du portefeuille',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: context.palette.text)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: context.palette.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.palette.subtleBorder),
            ),
            child: Column(
              children: [
                _property('Nom', wallet.name, Icons.drive_file_rename_outline),
                const Divider(height: 1),
                _property('Type', wallet.type, Icons.category_outlined),
                const Divider(height: 1),
                _property('Solde actuel', _money(wallet.balance), Icons.account_balance_wallet_outlined),
                const Divider(height: 1),
                _property('Date de création', _date(wallet.createdAt), Icons.calendar_today_outlined),
                const Divider(height: 1),
                _property('Identifiant', '#${wallet.id}', Icons.tag),
              ],
            ),
          ),
          const SizedBox(height: 24),
          WalletHistory(walletId: wallet.id),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _deleting ? null : _editWallet,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Modifier le portefeuille'),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.palette.accent,
                side: BorderSide(color: context.palette.accent),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _deleting ? null : _deleteWallet,
              icon: _deleting
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.delete_outline),
              label: const Text('Supprimer le portefeuille'),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.palette.alert,
                side: BorderSide(color: context.palette.alert),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'La suppression nécessite une confirmation et le code PIN. '
            'Les portefeuilles ayant un historique financier sont protégés et ne peuvent pas être supprimés.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.palette.secondaryText, fontSize: 12, height: 1.5),
          ),
        ],
      ),
    );
  }
}
