import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/monthly_budget_service.dart';
import '../../../app/theme/app_palette.dart';

class BudgetRenewalScreen extends StatefulWidget {
  const BudgetRenewalScreen({super.key});

  @override
  State<BudgetRenewalScreen> createState() => _BudgetRenewalScreenState();
}

class _BudgetRenewalScreenState extends State<BudgetRenewalScreen> {
  final _service = MonthlyBudgetService(appDatabase);
  BudgetRenewalMode? _mode;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _load() async {
    try {
      final mode = await _service.getRenewalMode();
      if (mounted) setState(() => _mode = mode);
    } catch (_) {
      _message('Impossible de charger ce réglage.');
    }
  }

  Future<void> _select(BudgetRenewalMode mode) async {
    if (_saving || mode == _mode) return;
    setState(() => _saving = true);
    try {
      await _service.setRenewalMode(mode);
      if (mounted) setState(() => _mode = mode);
      _message('Renouvellement enregistré.');
    } catch (_) {
      _message('Impossible d’enregistrer ce réglage.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          'Renouvellement du budget',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: context.palette.text,
          ),
        ),
        backgroundColor: context.palette.background,
        elevation: 0,
      ),
      body: _mode == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Choisissez ce qui se passe au début de chaque mois. '
                  'Le budget du mois en cours n’est pas modifié.',
                  style: TextStyle(
                      fontSize: 13, height: 1.5, color: context.palette.secondaryText),
                ),
                const SizedBox(height: 20),
                _option(
                  BudgetRenewalMode.carryOver,
                  'Reconduire le même montant',
                  'Le dernier budget défini s’applique au mois suivant.',
                ),
                const SizedBox(height: 14),
                _option(
                  BudgetRenewalMode.reset,
                  'Repartir à 0',
                  'Vous définissez un nouveau budget chaque mois.',
                ),
              ],
            ),
    );
  }

  Widget _option(BudgetRenewalMode mode, String title, String subtitle) {
    final selected = _mode == mode;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: () => _select(mode),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color:
                  selected ? context.palette.accent : context.palette.border,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color:
                    selected ? context.palette.accent : context.palette.mutedText,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.palette.text,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: TextStyle(
                          fontSize: 12, color: context.palette.secondaryText),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
