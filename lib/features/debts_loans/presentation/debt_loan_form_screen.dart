import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/debt_loan_service.dart';
import '../../../core/notifications/debt_loan_notification_service.dart';

class DebtLoanFormScreen extends StatefulWidget {
  final String initialType;

  const DebtLoanFormScreen({super.key, required this.initialType});

  @override
  State<DebtLoanFormScreen> createState() => _DebtLoanFormScreenState();
}

class _DebtLoanFormScreenState extends State<DebtLoanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _personController = TextEditingController();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _service = DebtLoanService(appDatabase);

  late String _type;
  DateTime? _dueDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
  }

  @override
  void dispose() {
    _personController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Choisir la date d’échéance',
      cancelText: 'ANNULER',
      confirmText: 'VALIDER',
    );
    if (picked != null && mounted) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = int.parse(_amountController.text.replaceAll(RegExp(r'[^0-9]'), ''));
    setState(() => _saving = true);

    try {
      await _service.createDossier(
        personName: _personController.text,
        type: _type,
        initialAmount: amount,
        dueDate: _dueDate,
        description: _descriptionController.text,
      );
      if (_dueDate != null) {
        try {
          await DebtLoanNotificationService.instance.syncReminders(
            requestPermission: true,
          );
        } catch (_) {
          // A notification issue must not undo a saved dossier.
        }
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible d’enregistrer le dossier : $error')),
      );
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDebt = _type == 'debt';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Nouveau dossier', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDebt ? const Color(0xFFFEF2F2) : const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  isDebt
                      ? 'Enregistre une somme que tu dois rembourser.'
                      : 'Enregistre une somme que tu as prêtée et que tu dois recevoir.',
                  style: TextStyle(
                    color: isDebt ? const Color(0xFF991B1B) : const Color(0xFF166534),
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Text('Type de dossier', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                items: const [
                  DropdownMenuItem(value: 'debt', child: Text('Dette — je dois rembourser')),
                  DropdownMenuItem(value: 'loan', child: Text('Prêt — je dois recevoir')),
                ],
                onChanged: _saving ? null : (value) {
                  if (value != null) setState(() => _type = value);
                },
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _personController,
                textCapitalization: TextCapitalization.words,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Nom de la personne *',
                  hintText: 'Ex. : Amadou Traoré',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Le nom de la personne est obligatoire.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Montant initial *',
                  hintText: 'Ex. : 25000',
                  suffixText: 'FCFA',
                  prefixIcon: Icon(Icons.payments_outlined),
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (value) {
                  final amount = int.tryParse((value ?? '').replaceAll(RegExp(r'[^0-9]'), ''));
                  if (amount == null || amount <= 0) {
                    return 'Saisis un montant supérieur à zéro.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              const Text('Date d’échéance (facultative)', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _saving ? null : _pickDueDate,
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(_dueDate == null ? 'Choisir une date' : _formatDate(_dueDate!)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  alignment: Alignment.centerLeft,
                ),
              ),
              if (_dueDate != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _saving ? null : () => setState(() => _dueDate = null),
                    child: const Text('Retirer la date'),
                  ),
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Description (facultative)',
                  hintText: 'Ajouter une précision...',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_saving ? 'Enregistrement...' : 'Enregistrer le dossier'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: const Color(0xFF1E3A8A),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
