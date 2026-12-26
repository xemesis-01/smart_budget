import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/debt_loan_service.dart';
import '../../../core/database/services/wallet_service.dart';
import '../../../core/notifications/debt_loan_notification_service.dart';
import '../../../core/security/pin_confirmation.dart';
import 'debt_loan_form_screen.dart';
import '../../../app/theme/app_palette.dart';

enum _DossierAction { edit, abandon, delete }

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
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _dossier = widget.dossier;
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        _service.getDossiers(),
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

  Future<void> _syncReminders() async {
    try {
      await DebtLoanNotificationService.instance.syncReminders();
    } catch (_) {
      // A notification issue must not affect the saved data.
    }
  }

  /// Runs a change once the PIN is validated. Returns true when it succeeded.
  Future<bool> _runWithPin(
    Future<void> Function() change, {
    required String failure,
  }) async {
    if (_busy || !mounted) return false;
    if (!await confirmWithPin(context) || !mounted) return false;

    setState(() => _busy = true);
    try {
      await change();
      await _syncReminders();
      return true;
    } catch (error) {
      _message(error is StateError ? error.message : failure);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm({
    required String title,
    required String content,
    required String confirmLabel,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded,
            color: context.palette.alert, size: 32),
        title: Text(title),
        content: SingleChildScrollView(child: Text(content)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Retour'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: context.palette.alert),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _editDossier() async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DebtLoanFormScreen(
          initialType: _dossier.type,
          dossier: _dossier,
          canChangeType: _repayments.isEmpty,
        ),
      ),
    );
    if (updated != true || !mounted) return;
    await _load();
    _message('Dossier modifié.');
  }

  Future<void> _abandonRemaining() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _AbandonDialog(
        remaining: _money(_dossier.remainingAmount),
      ),
    );
    if (reason == null) return;

    final done = await _runWithPin(
      () => _service.abandonRemaining(dossierId: _dossier.id, reason: reason),
      failure: 'Impossible d’abandonner ce solde.',
    );
    if (!done) return;
    await _load();
    _message('Solde abandonné. Le dossier est dans les archives.');
  }

  Future<void> _deleteDossier() async {
    final confirmed = await _confirm(
      title: 'Supprimer ce dossier ?',
      content: 'Le dossier de « ${_dossier.personName} » et son historique de '
          'remboursements seront supprimés définitivement. Les mouvements déjà '
          'enregistrés dans vos portefeuilles seront conservés.',
      confirmLabel: 'Continuer',
    );
    if (!confirmed) return;

    final done = await _runWithPin(
      () => _service.deleteDossier(_dossier.id),
      failure: 'Impossible de supprimer ce dossier.',
    );
    if (!done || !mounted) return;
    _message('Dossier supprimé.');
    Navigator.of(context).pop();
  }

  Future<void> _cancelRepayment(DebtLoanRepaymentRecord repayment) async {
    final confirmed = await _confirm(
      title: 'Annuler ce remboursement ?',
      content: 'Les ${_money(repayment.amount)} seront de nouveau dus. '
          '${repayment.walletId == null ? 'Aucun portefeuille ne sera modifié.' : 'Un mouvement inverse sera enregistré dans le portefeuille.'} '
          'Le remboursement restera visible dans l’historique.',
      confirmLabel: 'Continuer',
    );
    if (!confirmed) return;

    final done = await _runWithPin(
      () => _service.cancelRepayment(repayment.id),
      failure: 'Impossible d’annuler ce remboursement.',
    );
    if (!done) return;
    await _load();
    _message('Remboursement annulé.');
  }

  Future<void> _addRepayment() async {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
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
                Text(
                  _dossier.type == 'debt'
                      ? 'Déduire le remboursement de :'
                      : 'Ajouter le remboursement à :',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: selectedWalletId ?? 0,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Portefeuille'),
                  items: [
                    const DropdownMenuItem<int>(
                      value: 0,
                      child: Text('Sans portefeuille'),
                    ),
                    ..._wallets.map((wallet) => DropdownMenuItem<int>(
                      value: wallet.id,
                      child: Text('${wallet.name} — ${_money(wallet.balance)}'),
                    )),
                  ],
                  onChanged: (value) => setDialogState(
                    () => selectedWalletId = value == null || value == 0 ? null : value,
                  ),
                ),
                if (_dossier.type == 'debt' && selectedWalletId != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Solde disponible : ${_money(_wallets.firstWhere((w) => w.id == selectedWalletId).balance)}',
                      style: TextStyle(fontSize: 12, color: context.palette.secondaryText),
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  'Tu peux aussi enregistrer le remboursement sans portefeuille.',
                  style: TextStyle(fontSize: 12, color: context.palette.secondaryText),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: noteController,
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
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                final amount = int.tryParse(amountController.text.trim());
                if (amount == null || amount <= 0 ||
                    amount > _dossier.remainingAmount) {
                  return;
                }
                if (_dossier.type == 'debt' && selectedWalletId != null &&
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
          walletId: selectedWalletId,
          description: noteController.text.trim().isEmpty ? null : noteController.text.trim(),
        );
        await _syncReminders();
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
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: const Text('Détail du dossier', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: context.palette.background,
        elevation: 0,
        actions: [
          PopupMenuButton<_DossierAction>(
            tooltip: 'Actions du dossier',
            enabled: !_loading && !_busy,
            onSelected: (action) => switch (action) {
              _DossierAction.edit => _editDossier(),
              _DossierAction.abandon => _abandonRemaining(),
              _DossierAction.delete => _deleteDossier(),
            },
            itemBuilder: (_) => [
              if (_dossier.closedAt == null)
                const PopupMenuItem(
                  value: _DossierAction.edit,
                  child: Text('Modifier le dossier'),
                ),
              if (_dossier.closedAt == null && _dossier.remainingAmount > 0)
                const PopupMenuItem(
                  value: _DossierAction.abandon,
                  child: Text('Abandonner le solde'),
                ),
              PopupMenuItem(
                value: _DossierAction.delete,
                child: Text('Supprimer le dossier',
                    style: TextStyle(color: context.palette.alert)),
              ),
            ],
          ),
        ],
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
                            Expanded(
                              child: Text('Initial : ${_money(_dossier.initialAmount)}',
                                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
                            ),
                            const SizedBox(width: 12),
                            Text(status, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Card(
                    color: context.palette.surface,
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
                      onPressed: _busy ? null : _addRepayment,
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
                        color: context.palette.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: context.palette.subtleBorder),
                      ),
                      child: Text('Aucun remboursement enregistré.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: context.palette.secondaryText)),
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
            Expanded(child: Text(label, style: TextStyle(color: context.palette.secondaryText, fontSize: 13))),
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
      color: context.palette.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: cancelled ? context.palette.neutralSurface : context.palette.positiveSurface,
          child: Icon(cancelled ? Icons.undo : Icons.check, color: cancelled ? context.palette.secondaryText : context.palette.positive),
        ),
        title: Text(_money(repayment.amount),
            style: TextStyle(fontWeight: FontWeight.w700,
                decoration: cancelled ? TextDecoration.lineThrough : null)),
        subtitle: Text('${_date(repayment.date)} • $wallet'
            '${repayment.description == null ? '' : '\n${repayment.description}'}'
            '${cancelled ? '\nAnnulé le ${repayment.cancelledAt == null ? '' : _date(repayment.cancelledAt!)}' : ''}'),
        isThreeLine: repayment.description != null || cancelled,
        trailing: cancelled
            ? Text('Annulé', style: TextStyle(color: context.palette.secondaryText, fontSize: 12))
            : _dossier.closedAt != null
                ? Icon(Icons.check_circle, color: context.palette.positive)
                : IconButton(
                    tooltip: 'Annuler ce remboursement',
                    onPressed: _busy ? null : () => _cancelRepayment(repayment),
                    icon: Icon(Icons.undo_rounded, color: context.palette.secondaryText),
                  ),
      ),
    );
  }
}

class _AbandonDialog extends StatefulWidget {
  final String remaining;

  const _AbandonDialog({required this.remaining});

  @override
  State<_AbandonDialog> createState() => _AbandonDialogState();
}

class _AbandonDialogState extends State<_AbandonDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _controller.text.trim();
    if (reason.isEmpty) {
      setState(() => _error = 'Le motif est obligatoire.');
      return;
    }
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Abandonner le solde ?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Les ${widget.remaining} restants ne seront plus dus. Cette action '
              'est définitive et ne modifie aucun portefeuille.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Motif *',
                errorText: _error,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Retour'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Continuer')),
      ],
    );
  }
}
