import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/debt_loan_service.dart';
import '../../../core/database/services/wallet_service.dart';

class DebtLoanDetailScreen extends StatefulWidget {
  final DebtLoanRecord dossier;

  const DebtLoanDetailScreen({super.key, required this.dossier});

  @override
  State<DebtLoanDetailScreen> createState() => _DebtLoanDetailScreenState();
}

class _DebtLoanDetailScreenState extends State<DebtLoanDetailScreen> {
  final DebtLoanService _service = DebtLoanService(appDatabase);
  final WalletService _walletService = WalletService(appDatabase);

  late DebtLoanRecord _dossier;
  List<DebtLoanRepaymentRecord> _repayments = [];
  List<WalletBalance> _wallets = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _dossier = widget.dossier;
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        _service.getDossiers(type: _dossier.type),
        _service.getRepayments(_dossier.id),
        _walletService.watchWalletsWithBalances().first,
      ]);
      if (!mounted) return;
      final records = results[0] as List<DebtLoanRecord>;
      final updated = records.where((item) => item.id == _dossier.id);
      setState(() {
        if (updated.isNotEmpty) _dossier = updated.first;
        _repayments = results[1] as List<DebtLoanRepaymentRecord>;
        _wallets = results[2] as List<WalletBalance>;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _message('Impossible de charger le dossier : $error');
    }
  }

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

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addRepayment() async {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    bool linkWallet = false;
    int? selectedWalletId;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(_dossier.type == 'debt' ? 'Rembourser ma dette' : 'Enregistrer un remboursement reçu'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Solde restant : ${_money(_dossier.remainingAmount)}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                TextField(
                  controller: amountController,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Montant du remboursement',
                    suffixText: 'FCFA',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteController,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    labelText: 'Note (facultative)',
                  ),
                ),
                const SizedBox(height: 4),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: linkWallet,
                  onChanged: _wallets.isEmpty
                      ? null
                      : (value) => setDialogState(() {
                            linkWallet = value ?? false;
                            if (!linkWallet) selectedWalletId = null;
                          }),
                  title: Text(_dossier.type == 'debt'
                      ? 'Déduire d’un portefeuille'
                      : 'Ajouter à un portefeuille'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                if (linkWallet) ...[
                  DropdownButtonFormField<int>(
                    initialValue: selectedWalletId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Portefeuille'),
                    items: _wallets.map((wallet) => DropdownMenuItem(
                      value: wallet.id,
                      child: Text('${wallet.name} — ${_money(wallet.balance)}'),
                    )).toList(),
                    onChanged: (value) => setDialogState(() => selectedWalletId = value),
                  ),
                  if (_dossier.type == 'debt' && selectedWalletId != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Solde disponible : ${_money(_wallets.firstWhere((w) => w.id == selectedWalletId).balance)}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ),
                ],
                const SizedBox(height: 8),
                const Text(
                  'Tu peux aussi enregistrer le remboursement sans portefeuille.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                final amount = int.tryParse(amountController.text.trim());
                if (amount == null || amount <= 0 ||
                    amount > _dossier.remainingAmount ||
                    (linkWallet && selectedWalletId == null)) {
                  return;
                }
                if (_dossier.type == 'debt' && linkWallet &&
                    _wallets.firstWhere((w) => w.id == selectedWalletId).balance < amount) {
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      try {
        await _service.addRepayment(
          dossierId: _dossier.id,
          amount: int.parse(amountController.text.trim()),
          walletId: linkWallet ? selectedWalletId : null,
          description: noteController.text.trim().isEmpty ? null : noteController.text.trim(),
        );
        await _load();
        _message('Remboursement enregistré.');
      } catch (error) {
        _message(error is StateError || error is ArgumentError
            ? error.toString().replaceFirst('Bad state: ', '').replaceFirst('Invalid argument(s): ', '')
            : 'Impossible d’enregistrer le remboursement.');
      }
    }
    amountController.dispose();
    noteController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDebt = _dossier.type == 'debt';
    final status = _dossier.isAbandoned
        ? 'Abandonné'
        : _dossier.isCompleted
            ? 'Terminé'
            : _dossier.isOverdue
                ? 'En retard'
                : 'En cours';
    final statusColor = _dossier.isAbandoned
        ? const Color(0xFF64748B)
        : _dossier.isCompleted
            ? const Color(0xFF16A34A)
            : _dossier.isOverdue
                ? const Color(0xFFDC2626)
                : const Color(0xFF2563EB);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Détail du dossier', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDebt ? const Color(0xFF7F1D1D) : const Color(0xFF166534),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_dossier.personName,
                            style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Text(isDebt ? 'Dette à rembourser' : 'Prêt à recevoir',
                            style: const TextStyle(color: Colors.white70)),
                        const SizedBox(height: 20),
                        const Text('Montant restant', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        const SizedBox(height: 5),
                        Text(_money(_dossier.remainingAmount),
                            style: const TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Initial : ${_money(_dossier.initialAmount)}',
                                style: const TextStyle(color: Colors.white70, fontSize: 12)),
                            Text(status, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Card(
                    color: Colors.white,
                    elevation: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _infoRow('Date de création', _date(_dossier.createdAt)),
                          if (_dossier.dueDate != null)
                            _infoRow('Date d’échéance', _date(_dossier.dueDate!)),
                          _infoRow('Total remboursé', _money(_dossier.repaidAmount)),
                          if (_dossier.abandonedAmount > 0)
                            _infoRow('Solde abandonné', _money(_dossier.abandonedAmount)),
                          if (_dossier.description != null && _dossier.description!.isNotEmpty)
                            _infoRow('Description', _dossier.description!),
                          if (_dossier.abandonmentReason != null)
                            _infoRow('Motif de clôture', _dossier.abandonmentReason!),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (_dossier.remainingAmount > 0 && !_dossier.isAbandoned)
                    FilledButton.icon(
                      onPressed: _addRepayment,
                      icon: const Icon(Icons.payments_outlined),
                      label: const Text('Enregistrer un remboursement'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        backgroundColor: const Color(0xFF1E3A8A),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  const SizedBox(height: 22),
                  const Text('Historique des remboursements',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  if (_repayments.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: const Text('Aucun remboursement enregistré.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFF64748B))),
                    )
                  else
                    ..._repayments.map(_repaymentTile),
                ],
              ),
            ),
    );
  }

  Widget _infoRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 13))),
            const SizedBox(width: 12),
            Flexible(child: Text(value, textAlign: TextAlign.end,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
          ],
        ),
      );

  Widget _repaymentTile(DebtLoanRepaymentRecord repayment) {
    final cancelled = repayment.status == 'cancelled';
    final linkedWallets = _wallets.where((item) => item.id == repayment.walletId);
    final wallet = repayment.walletId == null
        ? 'Sans portefeuille'
        : linkedWallets.isEmpty
            ? 'Portefeuille associé'
            : linkedWallets.first.name;
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: cancelled ? const Color(0xFFF1F5F9) : const Color(0xFFDCFCE7),
          child: Icon(cancelled ? Icons.undo : Icons.check, color: cancelled ? const Color(0xFF64748B) : const Color(0xFF16A34A)),
        ),
        title: Text(_money(repayment.amount),
            style: TextStyle(fontWeight: FontWeight.w700,
                decoration: cancelled ? TextDecoration.lineThrough : null)),
        subtitle: Text('${_date(repayment.date)} • $wallet'
            '${repayment.description == null ? '' : '\n${repayment.description}'}'
            '${cancelled ? '\nAnnulé le ${repayment.cancelledAt == null ? '' : _date(repayment.cancelledAt!)}' : ''}'),
        isThreeLine: repayment.description != null || cancelled,
        trailing: cancelled
            ? const Text('Annulé', style: TextStyle(color: Color(0xFF64748B), fontSize: 12))
            : const Icon(Icons.check_circle, color: Color(0xFF16A34A)),
      ),
    );
  }
}
