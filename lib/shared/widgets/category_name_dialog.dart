import 'package:material_ui/material_ui.dart';

/// Asks for a category name. Returns null when cancelled.
class CategoryNameDialog extends StatefulWidget {
  final String title;
  final String confirmLabel;
  final String initialName;

  const CategoryNameDialog({
    super.key,
    this.title = 'Nouvelle catégorie',
    this.confirmLabel = 'Ajouter',
    this.initialName = '',
  });

  @override
  State<CategoryNameDialog> createState() => _CategoryNameDialogState();
}

class _CategoryNameDialogState extends State<CategoryNameDialog> {
  late final _controller = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 50,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Nom de la catégorie',
          hintText: 'Ex. : Animaux, Cadeaux...',
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
