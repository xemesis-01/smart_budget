import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/services/category_limit_service.dart';
import '../../../core/database/services/expense_category_service.dart';
import '../../../core/database/services/transaction_service.dart';
import '../../../core/database/services/wallet_service.dart';
import '../../../core/notifications/budget_alert_service.dart';
import '../../../core/utils/money_format.dart';
import 'category_limit_notice.dart';
import 'category_name_dialog.dart';
import '../../../app/theme/app_palette.dart';

class ExpenseFormScreen extends StatefulWidget {
  const ExpenseFormScreen({super.key});

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _walletService = WalletService(appDatabase);
  final _transactionService = TransactionService(appDatabase);
  final _categoryService = ExpenseCategoryService(appDatabase);
  final _limitService = CategoryLimitService(appDatabase);

  int? _selectedWalletId;
  String? _selectedCategoryName;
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
      helpText: 'Date de la dépense',
      cancelText: 'Annuler',
      confirmText: 'Valider',
    );

    if (selected != null && mounted) {
      setState(() => _selectedDate = selected);
    }
  }

  Future<void> _addCategory() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const CategoryNameDialog(),
    );

    if (name == null || name.trim().isEmpty || !mounted) return;

    try {
      await _categoryService.addCategory(name);
      if (!mounted) return;
      setState(() => _selectedCategoryName = name.trim().replaceAll(
            RegExp(r'\s+'),
            ' ',
          ));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Catégorie ajoutée avec succès.')),
      );
    } catch (error) {
      if (!mounted) return;
      final message = error is StateError
          ? error.message
          : 'Impossible d’ajouter cette catégorie.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message.toString())),
      );
    }
  }

  Future<int> _exceededLimit(String category) async {
    try {
      final status =
          await _limitService.watchStatus(category, _selectedDate).first;
      return status?.exceeded ?? 0;
    } catch (_) {
      // The expense is already saved: a failed check must not report an error.
      return 0;
    }
  }

  Future<void> _saveExpense() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = int.parse(
      _amountController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    final walletId = _selectedWalletId;
    final category = _selectedCategoryName;
    if (walletId == null || category == null) return;

    setState(() => _isSaving = true);

    try {
      await _transactionService.addExpense(
        walletId: walletId,
        amount: amount,
        category: category,
        description: _descriptionController.text,
        date: _selectedDate,
      );

      unawaited(BudgetAlertService(appDatabase).notifyAfterExpense(
        amount: amount,
        category: category,
        date: _selectedDate,
      ));
      final exceeded = await _exceededLimit(category);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(exceeded > 0
              ? 'Dépense enregistrée. Plafond « $category » dépassé de ${formatFcfa(exceeded)}.'
              : 'Dépense enregistrée avec succès.'),
        ),
      );
      context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible d’enregistrer cette dépense. Réessayez.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajouter une dépense')),
      body: SafeArea(
        child: StreamBuilder<List<ExpenseCategoryUsage>>(
          stream: _categoryService.watchCategoriesByUsage(),
          builder: (context, categorySnapshot) {
            final categories =
                categorySnapshot.data ?? const <ExpenseCategoryUsage>[];

            if (categorySnapshot.hasError) {
              return const Center(
                child: Text('Impossible de charger les catégories.'),
              );
            }

            if (categorySnapshot.connectionState == ConnectionState.waiting &&
                categories.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            if (_selectedCategoryName == null && categories.isNotEmpty) {
              _selectedCategoryName = categories.first.category.name;
            }
            if (_selectedCategoryName != null &&
                !categories.any(
                  (item) => item.category.name == _selectedCategoryName,
                )) {
              _selectedCategoryName =
                  categories.isEmpty ? null : categories.first.category.name;
            }

            return StreamBuilder<List<WalletBalance>>(
              stream: _walletService.watchWalletsWithBalances(),
              builder: (context, walletSnapshot) {
                final wallets =
                    walletSnapshot.data ?? const <WalletBalance>[];

                if (walletSnapshot.hasError) {
                  return const Center(
                    child: Text('Impossible de charger les portefeuilles.'),
                  );
                }

                if (walletSnapshot.connectionState == ConnectionState.waiting &&
                    wallets.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (wallets.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Tu dois d’abord créer un portefeuille pour enregistrer une dépense.',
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
                            color: context.palette.alert.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.trending_down_rounded,
                                color: context.palette.alert,
                                size: 28,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Enregistre une sortie d’argent depuis l’un de tes portefeuilles.',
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
                          'Montant dépensé (FCFA)',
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
                            hintText: 'Ex. : 5 000',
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
                          'Catégorie',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: context.palette.text,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedCategoryName,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            hintText: 'Choisir une catégorie',
                          ),
                          items: categories.map((item) {
                            final frequent = item.usageCount > 0;
                            return DropdownMenuItem<String>(
                              value: item.category.name,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.category.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (frequent)
                                    Icon(
                                      Icons.star_rounded,
                                      size: 16,
                                      color: context.palette.accent,
                                    ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() => _selectedCategoryName = value);
                          },
                          validator: (value) => value == null
                              ? 'Choisis une catégorie.'
                              : null,
                        ),
                        if (_selectedCategoryName != null)
                          CategoryLimitNotice(
                            category: _selectedCategoryName!,
                            month: _selectedDate,
                            amountController: _amountController,
                          ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _addCategory,
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Créer une catégorie'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Portefeuille utilisé',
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
                          'Date de la dépense',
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
                            hintText: 'Ex. : Courses, transport, facture...',
                            border: OutlineInputBorder(),
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 28),
                        FilledButton(
                          onPressed: _isSaving ? null : _saveExpense,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.alert,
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
                              : const Text('Enregistrer la dépense'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
