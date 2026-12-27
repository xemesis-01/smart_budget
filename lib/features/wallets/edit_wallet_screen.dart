import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/services/wallet_service.dart';
import '../../app/theme/app_palette.dart';

class EditWalletScreen extends StatefulWidget {
  final WalletBalance wallet;

  const EditWalletScreen({super.key, required this.wallet});

  @override
  State<EditWalletScreen> createState() => _EditWalletScreenState();
}

class _EditWalletScreenState extends State<EditWalletScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late String _selectedType;
  late final TextEditingController _customTypeController;
  final WalletService _walletService = WalletService(appDatabase);
  bool _saving = false;

  final List<String> _walletTypes = [
    'Espèces',
    'Banque',
    'Mobile Money',
    'Autre',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.wallet.name);
    final standardTypes = ['Espèces', 'Banque', 'Mobile Money'];
    final isCustomType = !standardTypes.contains(widget.wallet.type) && widget.wallet.type != 'Autre';
    _selectedType = isCustomType ? 'Autre' : widget.wallet.type;
    _customTypeController = TextEditingController(
      text: isCustomType ? widget.wallet.type : '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _customTypeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;

    setState(() => _saving = true);
    try {
      await _walletService.updateWallet(
        walletId: widget.wallet.id,
        name: _nameController.text,
        type: _selectedType == 'Autre' ? _customTypeController.text.trim() : _selectedType,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Portefeuille modifié avec succès.')),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error is StateError ? error.message : 'Impossible de modifier le portefeuille.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: const Text('Modifier le portefeuille', style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: context.palette.background,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Nom du portefeuille', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameController,
                maxLength: maxWalletNameLength,
                decoration: InputDecoration(
                  hintText: 'Ex : Mon compte Orange Money',
                  filled: true,
                  fillColor: context.palette.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Veuillez saisir un nom.';
                  }
                  // The field counts an emoji once, the table twice.
                  return value.trim().length > maxWalletNameLength
                      ? 'Ce nom est trop long.'
                      : null;
                },
              ),
              const SizedBox(height: 20),
              const Text('Type de portefeuille', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _walletTypes.contains(_selectedType) ? _selectedType : 'Autre',
                decoration: InputDecoration(
                  filled: true,
                  fillColor: context.palette.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
                items: _walletTypes.map((type) => DropdownMenuItem(value: type, child: Text(type))).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedType = value;
                      if (value != 'Autre') _customTypeController.clear();
                    });
                  }
                },
              ),
              if (_selectedType == 'Autre') ...[
                const SizedBox(height: 14),
                const Text('Précisez le type de portefeuille', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _customTypeController,
                  maxLength: maxWalletTypeLength,
                  decoration: InputDecoration(
                    hintText: 'Ex : Caisse, épargne, portefeuille crypto...',
                    filled: true,
                    fillColor: context.palette.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Veuillez préciser le type.';
                    }
                    return value.trim().length > maxWalletTypeLength
                        ? 'Ce type est trop long.'
                        : null;
                  },
                ),
              ],
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _saving
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Enregistrer les modifications', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
