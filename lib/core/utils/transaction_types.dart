/// Label of each transaction type and its effect on the wallet balance.
/// The signs must match the balance computed in `wallet_service.dart`.
const _types = <String, (String, int)>{
  'income': ('Revenu', 1),
  'expense': ('Dépense', -1),
  'initial_balance': ('Solde initial', 1),
  'savings_transfer_in': ('Retrait d’épargne', 1),
  'savings_transfer_out': ('Versement épargne', -1),
  'debt_repayment_out': ('Remboursement de dette', -1),
  'debt_repayment_reversal_in': ('Annulation de remboursement de dette', 1),
  'loan_repayment_in': ('Remboursement de prêt reçu', 1),
  'loan_repayment_reversal_out': (
    'Annulation de remboursement de prêt reçu',
    -1,
  ),
};

String transactionTypeLabel(String type) => _types[type]?.$1 ?? type;

/// Amount as it affects the wallet: negative when money leaves it.
int signedTransactionAmount(String type, int amount) =>
    (_types[type]?.$2 ?? 0) * amount;
