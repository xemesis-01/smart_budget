import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/savings_service.dart';
import '../../../core/database/services/wallet_service.dart';
import '../../../core/security/pin_service.dart';

class SavingsScreen extends StatefulWidget {
  const SavingsScreen({super.key});

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  final SavingsService savingsService = SavingsService(appDatabase);
  final WalletService walletService = WalletService(appDatabase);
  final PinService pinService = PinService();
  late Future<void> loading;

  int totalSaved = 0;
  List<SavingsGoalBalance> goals = [];
  List<SavingsOperation> operations = [];
  List<WalletBalance> wallets = [];

  @override
  void initState() {
    super.initState();
    loading = _load();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      savingsService.getTotalSaved(),
      savingsService.getGoals(),
      savingsService.getRecentOperations(),
      walletService.watchWalletsWithBalances().first,
    ]);
    if (!mounted) return;
    setState(() {
      totalSaved = results[0] as int;
      goals = results[1] as List<SavingsGoalBalance>;
      operations = results[2] as List<SavingsOperation>;
      wallets = results[3] as List<WalletBalance>;
    });
  }

  String _money(int amount) {
    final value = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < value.length; i++) {
      if (i > 0 && (value.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(value[i]);
    }
    return '${amount < 0 ? '-' : ''}${buffer.toString()} FCFA';
  }

  Future<void> _createGoal() async {
    final name = TextEditingController();
    final target = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nouvel objectif'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nom de l’objectif'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: target,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Montant à atteindre',
                suffixText: 'FCFA',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              final amount = int.tryParse(target.text.trim());
              if (name.text.trim().isEmpty || amount == null || amount <= 0) {
                return;
              }
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Créer'),
          ),
        ],
      ),
    );
    if (result == true) {
      try {
        await savingsService.createGoal(
          name: name.text,
          targetAmount: int.parse(target.text.trim()),
        );
        await _load();
      } catch (_) {
        _message('Impossible de créer cet objectif.');
      }
    }
    name.dispose();
    target.dispose();
  }

  Future<void> _editGoal(SavingsGoalBalance goal) async {
    final name = TextEditingController(text: goal.name);
    final target = TextEditingController(text: goal.targetAmount.toString());
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Modifier l’objectif'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nom de l’objectif'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: target,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Montant cible',
                suffixText: 'FCFA',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'cancel'),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'delete'),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
          FilledButton(
            onPressed: () {
              final amount = int.tryParse(target.text.trim());
              if (name.text.trim().isEmpty || amount == null || amount <= 0) {
                return;
              }
              Navigator.pop(dialogContext, 'save');
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );

    if (result == 'save') {
      try {
        await savingsService.updateGoal(
          goalId: goal.id,
          name: name.text,
          targetAmount: int.parse(target.text.trim()),
          deadline: goal.deadline,
        );
        await _load();
        _message('Objectif modifié.');
      } catch (error) {
        _message(error is StateError ? error.message : 'Modification impossible.');
      }
    } else if (result == 'delete') {
      await _deleteGoalWithPin(goal);
    }

    name.dispose();
    target.dispose();
  }

  Future<void> _deleteGoalWithPin(SavingsGoalBalance goal) async {
    final pinController = TextEditingController();
    final pin = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Supprimer définitivement l’objectif « ${goal.name} » ?'),
            const SizedBox(height: 8),
            const Text(
              'Son historique d’épargne associé sera également supprimé. '
              'Les mouvements déjà enregistrés dans les portefeuilles resteront dans leur historique.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: pinController,
              autofocus: true,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: 'Code PIN actuel',
                counterText: '',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              if (RegExp(r'^\d{4}.hasMatch(pinController.text)) {
                Navigator.pop(dialogContext, pinController.text);
              }
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Confirmer la suppression'),
          ),
        ],
      ),
    );
    pinController.dispose();

    if (pin == null) return;
    final isValid = await pinService.verifyPin(pin);
    if (!isValid) {
      _message('Code PIN incorrect. L’objectif n’a pas été supprimé.');
      return;
    }

    try {
      await savingsService.deleteGoal(goal.id);
      await _load();
      _message('Objectif supprimé.');
    } catch (error) {
      _message(error is StateError ? error.message : 'Suppression impossible.');
    }
  }

  Future<void> _closeGoal(SavingsGoalBalance goal) async {
    int? selectedWalletId;
    final result = await showDialog<bool>(context: context, builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text('Clôturer cet objectif ?'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Le montant de ${_money(goal.savedAmount)} sera retiré de cet objectif.'),
          const SizedBox(height: 12),
          const Text('Choisis un portefeuille pour y transférer l’argent, ou laisse ce champ vide pour un retrait sans portefeuille.'),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: selectedWalletId, isExpanded: true,
            decoration: const InputDecoration(labelText: 'Portefeuille (facultatif)'),
            items: wallets.map((wallet) => DropdownMenuItem(value: wallet.id, child: Text(wallet.name))).toList(),
            onChanged: (value) => setDialogState(() => selectedWalletId = value),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Clôturer')),
        ],
      ),
    ));
    if (result == true) {
      try {
        await savingsService.closeGoal(goalId: goal.id, walletId: selectedWalletId);
        await _load();
        _message('Objectif clôturé. Son historique est conservé.');
      } catch (error) {
        _message(error is StateError ? error.message : 'Clôture impossible.');
      }
    }
  }

  Future<void> _operation(SavingsGoalBalance goal, String type) async {
    final amountController = TextEditingController();
    final descriptionController = TextEditingController();
    bool linkWallet = false;
    int? selectedWalletId;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(type == 'deposit' ? 'Ajouter à l’épargne' : 'Retirer de l’épargne'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(goal.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Montant',
                    suffixText: 'FCFA',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Note (facultatif)',
                  ),
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: linkWallet,
                  onChanged: wallets.isEmpty
                      ? null
                      : (value) => setDialogState(() {
                            linkWallet = value ?? false;
                            if (!linkWallet) selectedWalletId = null;
                          }),
                  title: Text(
                    type == 'deposit'
                        ? 'Retirer le montant d’un portefeuille'
                        : 'Ajouter le montant à un portefeuille',
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                if (linkWallet) ...[
                  const SizedBox(height: 4),
                  DropdownButtonFormField<int>(
                    initialValue: selectedWalletId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Portefeuille'),
                    items: wallets.map((wallet) => DropdownMenuItem(
                      value: wallet.id,
                      child: Text('${wallet.name} — ${_money(wallet.balance)}'),
                    )).toList(),
                    onChanged: (value) => setDialogState(() {
                      selectedWalletId = value;
                    }),
                  ),
                ],
                if (type == 'deposit' && linkWallet && selectedWalletId != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Solde disponible : ${_money(wallets.firstWhere((w) => w.id == selectedWalletId).balance)}',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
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
                    (linkWallet && selectedWalletId == null)) {
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: Text(type == 'deposit' ? 'Confirmer l’ajout' : 'Confirmer le retrait'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      try {
        final amount = int.parse(amountController.text.trim());
        if (type == 'deposit') {
          await savingsService.deposit(
            goalId: goal.id,
            amount: amount,
            walletId: linkWallet ? selectedWalletId : null,
            description: descriptionController.text.trim().isEmpty
                ? null
                : descriptionController.text.trim(),
          );
        } else {
          await savingsService.withdraw(
            goalId: goal.id,
            amount: amount,
            walletId: linkWallet ? selectedWalletId : null,
            description: descriptionController.text.trim().isEmpty
                ? null
                : descriptionController.text.trim(),
          );
        }
        await _load();
        _message(type == 'deposit' ? 'Ajout enregistré.' : 'Retrait enregistré.');
      } catch (error) {
        _message(error is StateError ? error.message : 'Opération impossible.');
      }
    }
    amountController.dispose();
    descriptionController.dispose();
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Épargne', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () => setState(() { loading = _load(); }),
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: loading,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && goals.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          return RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E3A8A),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total épargné', style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 8),
                      Text(
                        _money(totalSaved),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${goals.length} objectif(s) • ${goals.where((g) => g.isCompleted).length} terminé(s)',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Mes objectifs', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    TextButton.icon(
                      onPressed: _createGoal,
                      icon: const Icon(Icons.add),
                      label: const Text('Créer'),
                    ),
                  ],
                ),
                if (goals.isEmpty)
                  _emptyCard(
                    'Aucun objectif pour le moment',
                    'Crée ton premier objectif pour commencer à épargner.',
                  )
                else
                  ...goals.map(_goalCard),
                const SizedBox(height: 24),
                const Text('Opérations récentes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                if (operations.isEmpty)
                  _emptyCard('Aucune opération', 'Tes ajouts et retraits apparaîtront ici.')
                else
                  ...operations.map(_operationTile),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _goalCard(SavingsGoalBalance goal) {
    final progress = (goal.savedAmount / goal.targetAmount).clamp(0.0, 1.0);
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.savings_outlined, color: Color(0xFF2563EB)),
                const SizedBox(width: 10),
                Expanded(child: Text(goal.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
                IconButton(tooltip: 'Modifier l’objectif', onPressed: () => _editGoal(goal),
                  icon: const Icon(Icons.edit_outlined, size: 20)),
                if (goal.isCompleted)
                  const Chip(label: Text('Atteint'), visualDensity: VisualDensity.compact),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_money(goal.savedAmount), style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(_money(goal.targetAmount), style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: const Color(0xFFE2E8F0),
                color: const Color(0xFF16A34A),
              ),
            ),
            const SizedBox(height: 4),
            Text('${(progress * 100).round()} % atteint', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
            const SizedBox(height: 12),
            if (goal.isCompleted) ...[
              SizedBox(width: double.infinity, child: FilledButton.icon(
                onPressed: () => _closeGoal(goal),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Clôturer l’objectif'),
              )),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _operation(goal, 'deposit'),
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: goal.savedAmount > 0 ? () => _operation(goal, 'withdrawal') : null,
                    icon: const Icon(Icons.remove),
                    label: const Text('Retirer'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _operationTile(SavingsOperation operation) {
    final isDeposit = operation.type == 'deposit';
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: CircleAvatar(
        backgroundColor: isDeposit ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
        child: Icon(
          isDeposit ? Icons.south_west : Icons.north_east,
          color: isDeposit ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
        ),
      ),
      title: Text(operation.goalName, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(operation.walletName == null
          ? (operation.description ?? (isDeposit ? 'Ajout sans portefeuille' : 'Retrait sans portefeuille'))
          : '${isDeposit ? 'Depuis' : 'Vers'} ${operation.walletName}'),
      trailing: Text(
        '${isDeposit ? '+' : '-'}${_money(operation.amount)}',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: isDeposit ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
        ),
      ),
    );
  }

  Widget _emptyCard(String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF64748B))),
        ],
      ),
    );
  }
}
).hasMatch(pinController.text)) {
                Navigator.pop(dialogContext, pinController.text);
              }
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Confirmer la suppression'),
          ),
        ],
      ),
    );
    pinController.dispose();

    if (pin == null) return;
    final isValid = await pinService.verifyPin(pin);
    if (!isValid) {
      _message('Code PIN incorrect. L’objectif n’a pas été supprimé.');
      return;
    }

    try {
      await savingsService.deleteGoal(goal.id);
      await _load();
      _message('Objectif supprimé.');
    } catch (error) {
      _message(error is StateError ? error.message : 'Suppression impossible.');
    }
  }

  Future<void> _closeGoal(SavingsGoalBalance goal) async {
    int? selectedWalletId;
    final result = await showDialog<bool>(context: context, builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text('Clôturer cet objectif ?'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Le montant de ${_money(goal.savedAmount)} sera retiré de cet objectif.'),
          const SizedBox(height: 12),
          const Text('Choisis un portefeuille pour y transférer l’argent, ou laisse ce champ vide pour un retrait sans portefeuille.'),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: selectedWalletId, isExpanded: true,
            decoration: const InputDecoration(labelText: 'Portefeuille (facultatif)'),
            items: wallets.map((wallet) => DropdownMenuItem(value: wallet.id, child: Text(wallet.name))).toList(),
            onChanged: (value) => setDialogState(() => selectedWalletId = value),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Clôturer')),
        ],
      ),
    ));
    if (result == true) {
      try {
        await savingsService.closeGoal(goalId: goal.id, walletId: selectedWalletId);
        await _load();
        _message('Objectif clôturé. Son historique est conservé.');
      } catch (error) {
        _message(error is StateError ? error.message : 'Clôture impossible.');
      }
    }
  }

  Future<void> _operation(SavingsGoalBalance goal, String type) async {
    final amountController = TextEditingController();
    final descriptionController = TextEditingController();
    bool linkWallet = false;
    int? selectedWalletId;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(type == 'deposit' ? 'Ajouter à l’épargne' : 'Retirer de l’épargne'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(goal.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Montant',
                    suffixText: 'FCFA',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Note (facultatif)',
                  ),
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: linkWallet,
                  onChanged: wallets.isEmpty
                      ? null
                      : (value) => setDialogState(() {
                            linkWallet = value ?? false;
                            if (!linkWallet) selectedWalletId = null;
                          }),
                  title: Text(
                    type == 'deposit'
                        ? 'Retirer le montant d’un portefeuille'
                        : 'Ajouter le montant à un portefeuille',
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                if (linkWallet) ...[
                  const SizedBox(height: 4),
                  DropdownButtonFormField<int>(
                    initialValue: selectedWalletId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Portefeuille'),
                    items: wallets.map((wallet) => DropdownMenuItem(
                      value: wallet.id,
                      child: Text('${wallet.name} — ${_money(wallet.balance)}'),
                    )).toList(),
                    onChanged: (value) => setDialogState(() {
                      selectedWalletId = value;
                    }),
                  ),
                ],
                if (type == 'deposit' && linkWallet && selectedWalletId != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Solde disponible : ${_money(wallets.firstWhere((w) => w.id == selectedWalletId).balance)}',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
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
                    (linkWallet && selectedWalletId == null)) {
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: Text(type == 'deposit' ? 'Confirmer l’ajout' : 'Confirmer le retrait'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      try {
        final amount = int.parse(amountController.text.trim());
        if (type == 'deposit') {
          await savingsService.deposit(
            goalId: goal.id,
            amount: amount,
            walletId: linkWallet ? selectedWalletId : null,
            description: descriptionController.text.trim().isEmpty
                ? null
                : descriptionController.text.trim(),
          );
        } else {
          await savingsService.withdraw(
            goalId: goal.id,
            amount: amount,
            walletId: linkWallet ? selectedWalletId : null,
            description: descriptionController.text.trim().isEmpty
                ? null
                : descriptionController.text.trim(),
          );
        }
        await _load();
        _message(type == 'deposit' ? 'Ajout enregistré.' : 'Retrait enregistré.');
      } catch (error) {
        _message(error is StateError ? error.message : 'Opération impossible.');
      }
    }
    amountController.dispose();
    descriptionController.dispose();
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Épargne', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () => setState(() { loading = _load(); }),
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: loading,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && goals.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          return RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E3A8A),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total épargné', style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 8),
                      Text(
                        _money(totalSaved),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${goals.length} objectif(s) • ${goals.where((g) => g.isCompleted).length} terminé(s)',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Mes objectifs', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    TextButton.icon(
                      onPressed: _createGoal,
                      icon: const Icon(Icons.add),
                      label: const Text('Créer'),
                    ),
                  ],
                ),
                if (goals.isEmpty)
                  _emptyCard(
                    'Aucun objectif pour le moment',
                    'Crée ton premier objectif pour commencer à épargner.',
                  )
                else
                  ...goals.map(_goalCard),
                const SizedBox(height: 24),
                const Text('Opérations récentes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                if (operations.isEmpty)
                  _emptyCard('Aucune opération', 'Tes ajouts et retraits apparaîtront ici.')
                else
                  ...operations.map(_operationTile),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _goalCard(SavingsGoalBalance goal) {
    final progress = (goal.savedAmount / goal.targetAmount).clamp(0.0, 1.0);
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.savings_outlined, color: Color(0xFF2563EB)),
                const SizedBox(width: 10),
                Expanded(child: Text(goal.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
                IconButton(tooltip: 'Modifier l’objectif', onPressed: () => _editGoal(goal),
                  icon: const Icon(Icons.edit_outlined, size: 20)),
                if (goal.isCompleted)
                  const Chip(label: Text('Atteint'), visualDensity: VisualDensity.compact),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_money(goal.savedAmount), style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(_money(goal.targetAmount), style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: const Color(0xFFE2E8F0),
                color: const Color(0xFF16A34A),
              ),
            ),
            const SizedBox(height: 4),
            Text('${(progress * 100).round()} % atteint', style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
            const SizedBox(height: 12),
            if (goal.isCompleted) ...[
              SizedBox(width: double.infinity, child: FilledButton.icon(
                onPressed: () => _closeGoal(goal),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Clôturer l’objectif'),
              )),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _operation(goal, 'deposit'),
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: goal.savedAmount > 0 ? () => _operation(goal, 'withdrawal') : null,
                    icon: const Icon(Icons.remove),
                    label: const Text('Retirer'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _operationTile(SavingsOperation operation) {
    final isDeposit = operation.type == 'deposit';
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: CircleAvatar(
        backgroundColor: isDeposit ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
        child: Icon(
          isDeposit ? Icons.south_west : Icons.north_east,
          color: isDeposit ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
        ),
      ),
      title: Text(operation.goalName, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(operation.walletName == null
          ? (operation.description ?? (isDeposit ? 'Ajout sans portefeuille' : 'Retrait sans portefeuille'))
          : '${isDeposit ? 'Depuis' : 'Vers'} ${operation.walletName}'),
      trailing: Text(
        '${isDeposit ? '+' : '-'}${_money(operation.amount)}',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: isDeposit ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
        ),
      ),
    );
  }

  Widget _emptyCard(String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF64748B))),
        ],
      ),
    );
  }
}
