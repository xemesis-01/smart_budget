import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/database/services/savings_service.dart';
import '../../../core/database/services/wallet_service.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/utils/money_input.dart';

class SavingsOperationInput {
  final int amount;
  final int? walletId;
  final String? description;

  const SavingsOperationInput({
    required this.amount,
    required this.walletId,
    required this.description,
  });
}

/// Adds money to [goal] or takes some out. Returns null when cancelled.
class SavingsOperationDialog extends StatefulWidget {
  final SavingsGoalBalance goal;
  final bool isDeposit;
  final List<WalletBalance> wallets;

  const SavingsOperationDialog({
    super.key,
    required this.goal,
    required this.isDeposit,
    required this.wallets,
  });

  @override
  State<SavingsOperationDialog> createState() => _SavingsOperationDialogState();
}

class _SavingsOperationDialogState extends State<SavingsOperationDialog> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  bool _linkWallet = false;
  WalletBalance? _wallet;
  String? _amountError;
  String? _walletError;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  String? _checkAmount(int? amount) {
    if (amount == null) return 'Indique un montant supérieur à 0.';
    if (!widget.isDeposit && amount > widget.goal.savedAmount) {
      return 'Cet objectif contient ${formatFcfa(widget.goal.savedAmount)}.';
    }
    if (widget.isDeposit && _wallet != null && amount > _wallet!.balance) {
      return 'Le solde du portefeuille est insuffisant.';
    }
    return null;
  }

  void _submit() {
    final amount = parseAmount(_amount.text);
    setState(() {
      _amountError = _checkAmount(amount);
      _walletError =
          _linkWallet && _wallet == null ? 'Choisis un portefeuille.' : null;
    });
    if (_amountError != null || _walletError != null) return;

    final note = _note.text.trim();
    Navigator.pop(
      context,
      SavingsOperationInput(
        amount: amount!,
        walletId: _wallet?.id,
        description: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDeposit = widget.isDeposit;
    return AlertDialog(
      title: Text(isDeposit ? 'Ajouter à l’épargne' : 'Retirer de l’épargne'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.goal.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Montant',
                suffixText: 'FCFA',
                errorText: _amountError,
                errorMaxLines: 2,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Note (facultatif)'),
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _linkWallet,
              onChanged: widget.wallets.isEmpty
                  ? null
                  : (value) => setState(() {
                        _linkWallet = value ?? false;
                        if (!_linkWallet) _wallet = null;
                      }),
              title: Text(
                isDeposit
                    ? 'Retirer le montant d’un portefeuille'
                    : 'Ajouter le montant à un portefeuille',
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            if (_linkWallet) ...[
              const SizedBox(height: 4),
              DropdownButtonFormField<WalletBalance>(
                initialValue: _wallet,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Portefeuille',
                  errorText: _walletError,
                ),
                items: [
                  for (final wallet in widget.wallets)
                    DropdownMenuItem(
                      value: wallet,
                      child: Text(
                        '${wallet.name} — ${formatFcfa(wallet.balance)}',
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _wallet = value),
              ),
            ],
            if (isDeposit && _wallet != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Solde disponible : ${formatFcfa(_wallet!.balance)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: context.palette.secondaryText,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(isDeposit ? 'Confirmer l’ajout' : 'Confirmer le retrait'),
        ),
      ],
    );
  }
}
