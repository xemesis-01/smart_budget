import 'package:material_ui/material_ui.dart';

import '../../../core/database/services/savings_service.dart';
import '../../../core/utils/date_format.dart';

class SavingsGoalInput {
  final String name;
  final int targetAmount;
  final DateTime? deadline;

  /// True when the user asked to delete the goal instead of saving it.
  final bool delete;

  const SavingsGoalInput({
    required this.name,
    required this.targetAmount,
    required this.deadline,
    this.delete = false,
  });
}

/// Creates a goal, or edits [goal]. Returns null when cancelled.
class SavingsGoalDialog extends StatefulWidget {
  final SavingsGoalBalance? goal;

  const SavingsGoalDialog({super.key, this.goal});

  @override
  State<SavingsGoalDialog> createState() => _SavingsGoalDialogState();
}

class _SavingsGoalDialogState extends State<SavingsGoalDialog> {
  late final _name = TextEditingController(text: widget.goal?.name);
  late final _target =
      TextEditingController(text: widget.goal?.targetAmount.toString());
  late DateTime? _deadline = widget.goal?.deadline;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = _deadline;
    final picked = await showDatePicker(
      context: context,
      initialDate:
          current == null || current.isBefore(today) ? today : current,
      firstDate: today,
      lastDate: DateTime(2100),
      helpText: 'Échéance de l’objectif',
      cancelText: 'Annuler',
      confirmText: 'Valider',
    );
    if (picked != null && mounted) setState(() => _deadline = picked);
  }

  void _submit() {
    final amount = int.tryParse(_target.text.replaceAll(RegExp(r'\s'), ''));
    if (_name.text.trim().isEmpty || amount == null || amount <= 0) {
      setState(() => _error = 'Indique un nom et un montant supérieur à 0.');
      return;
    }
    Navigator.pop(
      context,
      SavingsGoalInput(
        name: _name.text.trim(),
        targetAmount: amount,
        deadline: _deadline,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final goal = widget.goal;
    return AlertDialog(
      title: Text(goal == null ? 'Nouvel objectif' : 'Modifier l’objectif'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              maxLength: 100,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nom de l’objectif',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _target,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Montant à atteindre',
                suffixText: 'FCFA',
                errorText: _error,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: _pickDeadline,
                    icon: const Icon(Icons.event_outlined),
                    label: Text(
                      _deadline == null
                          ? 'Ajouter une échéance'
                          : 'Échéance : ${formatDate(_deadline!)}',
                    ),
                  ),
                ),
                if (_deadline != null)
                  IconButton(
                    tooltip: 'Retirer l’échéance',
                    onPressed: () => setState(() => _deadline = null),
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        if (goal != null)
          TextButton(
            onPressed: () => Navigator.pop(
              context,
              SavingsGoalInput(
                name: goal.name,
                targetAmount: goal.targetAmount,
                deadline: goal.deadline,
                delete: true,
              ),
            ),
            child: const Text('Supprimer'),
          ),
        FilledButton(
          onPressed: _submit,
          child: Text(goal == null ? 'Créer' : 'Enregistrer'),
        ),
      ],
    );
  }
}
