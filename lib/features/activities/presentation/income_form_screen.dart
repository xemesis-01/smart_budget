import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/services/transaction_service.dart';
import '../../../core/database/services/wallet_service.dart';
import '../../../app/theme/app_palette.dart';

class IncomeFormScreen extends StatefulWidget {
  const IncomeFormScreen({super.key});

  @override
  State<IncomeFormScreen> createState() => _IncomeFormScreenState();
}

class _IncomeFormScreenState extends State<IncomeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _walletService = WalletService(appDatabase);
  final _transactionService = TransactionService(appDatabase);

  int? _selectedWalletId;
  DateTime _selectedDate = DateTime.now();
  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Date du revenu',
      cancelText: 'Annuler',
      confirmText: 'Valider',
    );

    if (selected != null && mounted) {
      setState(() => _selectedDate = selected);
    }
  }

  Future<void> _saveIncome() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = int.parse(
      _amountController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    final walletId = _selectedWalletId;
    if (walletId == null) return;

    setState(() => _isSaving = true);

    try {
      await _transactionService.addIncome(
        walletId: walletId,
        amount: amount,
        description: _descriptionController.text,
        date: _selectedDate,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Revenu enregistré avec succès.')),
      );
      context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible d’enregistrer ce revenu. Réessayez.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajouter un revenu')),
      body: SafeArea(
        child: StreamBuilder<List<WalletBalance>>(
          stream: _walletService.watchWalletsWithBalances(),
          builder: (context, snapshot) {
            final wallets = snapshot.data ?? const <WalletBalance>[];

            if (snapshot.hasError) {
              return const Center(
                child: Text('Impossible de charger les portefeuilles.'),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting &&
                wallets.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            if (wallets.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Tu dois d’abord créer un portefeuille pour enregistrer un revenu.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15),
                  ),
                ),
              );
            }

            if (_selectedWalletId == null ||
                !wallets.any((wallet) => wallet.id == _selectedWalletId)) {
              _selectedWalletId = wallets.first.id;
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: context.palette.positive.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.trending_up_rounded,
                              color: context.palette.positive, size: 28),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Enregistre une entrée d’argent dans l’un de tes portefeuilles.',
                              style: TextStyle(
                                color: context.palette.text,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Montant reçu (FCFA)',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.palette.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'Ex. : 50 000',
                        suffixText: 'FCFA',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final amount = int.tryParse(
                          (value ?? '').replaceAll(RegExp(r'[^0-9]'), ''),
                        );
                        if (amount == null || amount <= 0) {
                          return 'Saisis un montant supérieur à zéro.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Portefeuille de réception',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.palette.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      initialValue: _selectedWalletId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                      items: wallets.map((wallet) {
                        return DropdownMenuItem<int>(
                          value: wallet.id,
                          child: Text(
                            '${wallet.name} • ${wallet.balance} FCFA',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() => _selectedWalletId = value);
                      },
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Date du revenu',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.palette.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _selectDate,
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(_formatDate(_selectedDate)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        alignment: Alignment.centerLeft,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Description (facultative)',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.palette.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 3,
                      maxLength: 200,
                      decoration: const InputDecoration(
                        hintText: 'Ex. : Salaire, vente, activité...',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 28),
                    FilledButton(
                      onPressed: _isSaving ? null : _saveIncome,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.positive,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Enregistrer le revenu'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
