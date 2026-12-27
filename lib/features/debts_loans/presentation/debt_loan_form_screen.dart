import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/debt_loan_service.dart';
import '../../../core/notifications/debt_loan_notification_service.dart';
import '../../../app/theme/app_palette.dart';

class DebtLoanFormScreen extends StatefulWidget {
  final String initialType;

  /// When provided, the form edits this dossier instead of creating one.
  final DebtLoanRecord? dossier;

  /// The type is locked once repayments have been recorded.
  final bool canChangeType;

  const DebtLoanFormScreen({
    super.key,
    required this.initialType,
    this.dossier,
    this.canChangeType = true,
  });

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
    final dossier = widget.dossier;
    if (dossier != null) {
      _personController.text = dossier.personName;
      _amountController.text = dossier.initialAmount.toString();
      _descriptionController.text = dossier.description ?? '';
      _dueDate = dossier.dueDate;
    }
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
      final dossier = widget.dossier;
      if (dossier == null) {
        await _service.createDossier(
          personName: _personController.text,
          type: _type,
          initialAmount: amount,
          dueDate: _dueDate,
          description: _descriptionController.text,
        );
      } else {
        await _service.updateDossier(
          id: dossier.id,
          personName: _personController.text,
          type: _type,
          initialAmount: amount,
          dueDate: _dueDate,
          description: _descriptionController.text,
        );
      }
      // Removing a due date must also remove its reminders.
      if (_dueDate != null || dossier?.dueDate != null) {
        try {
          await DebtLoanNotificationService.instance.syncReminders(
            requestPermission: _dueDate != null,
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
        SnackBar(
          content: Text(error is StateError
              ? error.message
              : 'Impossible d’enregistrer le dossier.'),
        ),
      );
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDebt = _type == 'debt';

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          widget.dossier == null ? 'Nouveau dossier' : 'Modifier le dossier',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: context.palette.background,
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
                  color: isDebt ? context.palette.alertSurface : context.palette.positiveSurface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  isDebt
                      ? 'Enregistre une somme que tu dois rembourser.'
                      : 'Enregistre une somme que tu as prêtée et que tu dois recevoir.',
                  style: TextStyle(
                    color: isDebt ? context.palette.alertText : context.palette.positiveText,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Text('Type de dossier', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _type,
                isExpanded: true,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  filled: true,
                  fillColor: context.palette.surface,
                  helperText: widget.canChangeType
                      ? null
                      : 'Le type ne peut plus changer après un remboursement.',
                ),
                items: const [
                  DropdownMenuItem(value: 'debt', child: Text('Dette — je dois rembourser')),
                  DropdownMenuItem(value: 'loan', child: Text('Prêt — je dois recevoir')),
                ],
                onChanged: _saving || !widget.canChangeType ? null : (value) {
                  if (value != null) setState(() => _type = value);
                },
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _personController,
                textCapitalization: TextCapitalization.words,
                maxLength: 120,
                decoration: InputDecoration(
                  labelText: 'Nom de la personne *',
                  hintText: 'Ex. : Amadou Traoré',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: context.palette.surface,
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
                decoration: InputDecoration(
                  labelText: 'Montant initial *',
                  hintText: 'Ex. : 25000',
                  suffixText: 'FCFA',
                  prefixIcon: Icon(Icons.payments_outlined),
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: context.palette.surface,
                ),
                validator: (value) {
                  final amount = int.tryParse((value ?? '').replaceAll(RegExp(r'[^0-9]'), ''));
                  if (amount == null || amount <= 0) {
                    return 'Saisis un montant supérieur à zéro.';
                  }
                  if (amount < (widget.dossier?.repaidAmount ?? 0)) {
                    return 'Le montant ne peut pas être inférieur au total déjà remboursé.';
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
                decoration: InputDecoration(
                  labelText: 'Description (facultative)',
                  hintText: 'Ajouter une précision...',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: context.palette.surface,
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
                label: Text(_saving
                    ? 'Enregistrement...'
                    : widget.dossier == null
                        ? 'Enregistrer le dossier'
                        : 'Enregistrer les modifications'),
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
