import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/monthly_budget_service.dart';
import '../../../app/theme/app_palette.dart';

class MonthlyBudgetScreen extends StatefulWidget {
  const MonthlyBudgetScreen({super.key});

  @override
  State<MonthlyBudgetScreen> createState() => _MonthlyBudgetScreenState();
}

class _MonthlyBudgetScreenState extends State<MonthlyBudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _service = MonthlyBudgetService(appDatabase);
  BudgetRenewalMode _renewalMode = BudgetRenewalMode.carryOver;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final summary = await _service.loadSummary();
    final renewalMode = await _service.getRenewalMode();
    if (!mounted) return;
    _amountController.text = summary.budget == 0 ? '' : summary.budget.toString();
    setState(() {
      _renewalMode = renewalMode;
      _loading = false;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await _service.saveBudget(int.parse(_amountController.text.trim()));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Budget mensuel enregistré.')),
      );
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’enregistrer le budget.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final month = DateTime.now();
    const months = [
      'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
      'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'
    ];
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: const Text('Budget mensuel'),
        backgroundColor: context.palette.background,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Budget de ${months[month.month - 1]} ${month.year}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: context.palette.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Définissez le montant maximum que vous souhaitez dépenser pendant le mois. Toutes vos dépenses seront comptabilisées, quel que soit le portefeuille utilisé.',
                      style: TextStyle(color: context.palette.secondaryText, height: 1.5),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Montant du budget',
                        suffixText: 'FCFA',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final amount = int.tryParse((value ?? '').trim());
                        if (amount == null || amount <= 0) {
                          return 'Saisissez un montant supérieur à zéro.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Enregistrer le budget'),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      _renewalMode == BudgetRenewalMode.carryOver
                          ? 'Le montant sera automatiquement reconduit au début du mois suivant. Vous pourrez le modifier à tout moment.'
                          : 'Le budget repartira à 0 au début du mois suivant. Vous pourrez le modifier à tout moment.',
                      style: TextStyle(fontSize: 13, color: context.palette.secondaryText),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
