import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/expense_category_service.dart';
import '../../activities/presentation/category_name_dialog.dart';

enum _CategoryAction { rename, delete }

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _service = ExpenseCategoryService(appDatabase);
  late final _categories = _service.watchCategoriesByUsage();

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(
    Future<void> Function() change, {
    required String success,
  }) async {
    try {
      await change();
      _message(success);
    } catch (error) {
      _message(error is StateError
          ? error.message
          : 'Impossible de modifier les catégories.');
    }
  }

  Future<void> _add() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const CategoryNameDialog(),
    );
    if (name == null) return;
    await _run(() => _service.addCategory(name), success: 'Catégorie ajoutée.');
  }

  Future<void> _rename(ExpenseCategory category) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => CategoryNameDialog(
        title: 'Renommer la catégorie',
        confirmLabel: 'Enregistrer',
        initialName: category.name,
      ),
    );
    if (name == null || name == category.name) return;
    await _run(
      () => _service.renameCategory(category.id, name),
      success: 'Catégorie renommée.',
    );
  }

  Future<void> _delete(ExpenseCategory category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded,
            color: Color(0xFFDC2626), size: 32),
        title: const Text('Supprimer cette catégorie ?'),
        content: Text(
          '« ${category.name} » ne sera plus proposée et son plafond sera '
          'supprimé. Les dépenses déjà enregistrées garderont ce nom.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(
      () => _service.deleteCategory(category.id),
      success: 'Catégorie supprimée.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Catégories',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xFF172033),
          ),
        ),
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle catégorie'),
      ),
      body: StreamBuilder<List<ExpenseCategoryUsage>>(
        stream: _categories,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Impossible de charger les catégories.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
            children: [
              const Text(
                'Les catégories les plus utilisées apparaissent en premier. '
                'Celles fournies par défaut peuvent être renommées, mais pas supprimées.',
                style: TextStyle(
                    fontSize: 13, height: 1.5, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 20),
              ...snapshot.data!.map(_categoryCard),
            ],
          );
        },
      ),
    );
  }

  Widget _categoryCard(ExpenseCategoryUsage item) {
    final category = item.category;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD8E1ED)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF172033),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${item.usageCount} dépense(s)'
                  '${category.isDefault ? ' • Par défaut' : ''}',
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          PopupMenuButton<_CategoryAction>(
            tooltip: 'Actions pour ${category.name}',
            iconColor: const Color(0xFF64748B),
            onSelected: (action) => switch (action) {
              _CategoryAction.rename => _rename(category),
              _CategoryAction.delete => _delete(category),
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: _CategoryAction.rename,
                child: Text('Renommer'),
              ),
              if (!category.isDefault)
                const PopupMenuItem(
                  value: _CategoryAction.delete,
                  child: Text('Supprimer',
                      style: TextStyle(color: Color(0xFFDC2626))),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
