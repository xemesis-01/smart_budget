import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/category_limit_service.dart';
import '../../../core/utils/money_format.dart';
import '../../../app/theme/app_palette.dart';

class CategoryLimitsScreen extends StatefulWidget {
  const CategoryLimitsScreen({super.key});

  @override
  State<CategoryLimitsScreen> createState() => _CategoryLimitsScreenState();
}

class _CategoryLimitsScreenState extends State<CategoryLimitsScreen> {
  final _service = CategoryLimitService(appDatabase);
  late final _statuses = _service.watchStatuses(DateTime.now());

  Future<void> _edit(CategoryLimitStatus status) async {
    final result = await showDialog<({int? limit})>(
      context: context,
      builder: (_) => _LimitDialog(status: status),
    );
    if (result == null) return;

    String message;
    try {
      await _service.setLimit(status.categoryId, result.limit);
      message =
          result.limit == null ? 'Plafond retiré.' : 'Plafond enregistré.';
    } catch (_) {
      message = 'Impossible d’enregistrer ce plafond.';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          'Limites par catégorie',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: context.palette.text,
          ),
        ),
        backgroundColor: context.palette.background,
        elevation: 0,
      ),
      body: StreamBuilder<List<CategoryLimitStatus>>(
        stream: _statuses,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Impossible de charger les plafonds.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Le plafond s’applique à chaque mois. En cas de dépassement, '
                'vous êtes averti mais la dépense reste possible.',
                style: TextStyle(
                    fontSize: 13, height: 1.5, color: context.palette.secondaryText),
              ),
              const SizedBox(height: 20),
              ...snapshot.data!.map(_limitCard),
            ],
          );
        },
      ),
    );
  }

  Widget _limitCard(CategoryLimitStatus status) {
    final hasLimit = status.limit != null;
    final exceeded = status.exceeded > 0;
    final color = exceeded ? context.palette.alert : context.palette.accent;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => _edit(status),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.palette.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      status.name,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.palette.text,
                      ),
                    ),
                  ),
                  if (!hasLimit)
                    Text(
                      'Définir',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.palette.accent,
                      ),
                    ),
                  Icon(Icons.chevron_right_rounded,
                      color: context.palette.mutedText),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                hasLimit
                    ? '${formatFcfa(status.spent)} sur ${formatFcfa(status.limit!)}'
                    : '${formatFcfa(status.spent)} dépensés ce mois',
                style: TextStyle(fontSize: 12, color: context.palette.secondaryText),
              ),
              if (hasLimit) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: status.progress,
                    minHeight: 8,
                    backgroundColor: context.palette.subtleBorder,
                    color: color,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  exceeded
                      ? 'Dépassé de ${formatFcfa(status.exceeded)}'
                      : 'Reste ${formatFcfa(status.remaining)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Returns the new limit, `(limit: null)` to remove it, or null if cancelled.
class _LimitDialog extends StatefulWidget {
  final CategoryLimitStatus status;

  const _LimitDialog({required this.status});

  @override
  State<_LimitDialog> createState() => _LimitDialogState();
}

class _LimitDialogState extends State<_LimitDialog> {
  late final _controller =
      TextEditingController(text: widget.status.limit?.toString() ?? '');
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final amount = int.tryParse(_controller.text);
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Saisissez un montant supérieur à zéro.');
      return;
    }
    Navigator.of(context).pop((limit: amount));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Plafond « ${widget.status.name} »'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(12),
        ],
        decoration: InputDecoration(
          labelText: 'Montant par mois',
          suffixText: 'FCFA',
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        if (widget.status.limit != null)
          TextButton(
            onPressed: () => Navigator.of(context).pop((limit: null)),
            child: const Text('Retirer'),
          ),
        FilledButton(onPressed: _submit, child: const Text('Enregistrer')),
      ],
    );
  }
}
