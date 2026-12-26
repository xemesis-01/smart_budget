import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/database/services/debt_loan_service.dart';
import '../../../core/database/services/wallet_service.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/utils/money_input.dart';

class RepaymentInput {
  final int amount;
  final int? walletId;
  final String? description;

  const RepaymentInput({
    required this.amount,
    required this.walletId,
    required this.description,
  });
}

/// Enters a repayment for [dossier]. Returns null when cancelled.
class RepaymentDialog extends StatefulWidget {
  final DebtLoanRecord dossier;
  final List<WalletBalance> wallets;

  const RepaymentDialog({
    super.key,
    required this.dossier,
    required this.wallets,
  });

  @override
  State<RepaymentDialog> createState() => _RepaymentDialogState();
}

class _RepaymentDialogState extends State<RepaymentDialog> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  WalletBalance? _wallet;
  String? _error;

  bool get _isDebt => widget.dossier.type == 'debt';

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  String? _checkAmount(int? amount) {
    if (amount == null) return 'Indique un montant supérieur à 0.';
    if (amount > widget.dossier.remainingAmount) {
      return 'Le montant dépasse le solde restant.';
    }
    if (_isDebt && _wallet != null && amount > _wallet!.balance) {
      return 'Le solde du portefeuille est insuffisant.';
    }
    return null;
  }

  void _submit() {
    final amount = parseAmount(_amount.text);
    setState(() => _error = _checkAmount(amount));
    if (_error != null) return;

    final note = _note.text.trim();
    Navigator.pop(
      context,
      RepaymentInput(
        amount: amount!,
        walletId: _wallet?.id,
        description: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hintStyle =
        TextStyle(fontSize: 12, color: context.palette.secondaryText);
    return AlertDialog(
      title: Text(
        _isDebt ? 'Rembourser ma dette' : 'Enregistrer un remboursement reçu',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Solde restant : ${formatFcfa(widget.dossier.remainingAmount)}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _amount,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Montant du remboursement',
                suffixText: 'FCFA',
                errorText: _error,
                errorMaxLines: 2,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _isDebt
                  ? 'Déduire le remboursement de :'
                  : 'Ajouter le remboursement à :',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<WalletBalance?>(
              initialValue: _wallet,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Portefeuille'),
              items: [
                const DropdownMenuItem(child: Text('Sans portefeuille')),
                for (final wallet in widget.wallets)
                  DropdownMenuItem(
                    value: wallet,
                    child:
                        Text('${wallet.name} — ${formatFcfa(wallet.balance)}'),
                  ),
              ],
              onChanged: (value) => setState(() => _wallet = value),
            ),
            if (_isDebt && _wallet != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Solde disponible : ${formatFcfa(_wallet!.balance)}',
                  style: hintStyle,
                ),
              ),
            const SizedBox(height: 8),
            Text(
              'Tu peux aussi enregistrer le remboursement sans portefeuille.',
              style: hintStyle,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _note,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'Description (facultative)',
                alignLabelWithHint: true,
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
        FilledButton(onPressed: _submit, child: const Text('Enregistrer')),
      ],
    );
  }
}
