
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/services/wallet_service.dart';
import '../../app/theme/app_palette.dart';

class AddWalletScreen extends StatefulWidget {
  const AddWalletScreen({super.key});

  @override
  State<AddWalletScreen> createState() => _AddWalletScreenState();
}

class _AddWalletScreenState extends State<AddWalletScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController nameController =
      TextEditingController();

  final TextEditingController balanceController =
      TextEditingController();

  String selectedType = 'Mobile Money';
  final TextEditingController customTypeController = TextEditingController();

  late final WalletService walletService =
      WalletService(appDatabase);

  bool isSaving = false;

  final List<String> walletTypes = [
    'Espèces',
    'Banque',
    'Mobile Money',
    'Autre',
  ];

  @override
  void dispose() {
    nameController.dispose();
    balanceController.dispose();
    customTypeController.dispose();
    super.dispose();
  }

  Future<void> _createWallet() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() {
      isSaving = true;
    });

    try {
      await walletService.createWallet(
        name: nameController.text.trim(),
        type: selectedType == 'Autre' ? customTypeController.text.trim() : selectedType,
        initialBalance: int.parse(
          balanceController.text.trim(),
        ),
      );

      if (!mounted) return;

      messenger.showSnackBar(
        const SnackBar(
          content: Text('Portefeuille créé avec succès !'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );

      navigator.pop();
    } catch (error) {
      if (!mounted) return;

      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Impossible de créer le portefeuille.',
          ),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          'Créer un portefeuille',
          style: TextStyle(
            color: context.palette.text,
            fontWeight: FontWeight.w700,
          ),
        ),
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
              Text(
                'Informations du portefeuille',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: context.palette.text,
                ),
              ),
              const SizedBox(height: 22),

              const Text('Nom du portefeuille'),
              const SizedBox(height: 8),

              TextFormField(
                controller: nameController,
                maxLength: maxWalletNameLength,
                decoration: InputDecoration(
                  hintText: 'Ex : Mon compte Orange Money',
                  filled: true,
                  fillColor: context.palette.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Veuillez saisir un nom.';
                  }
                  // The field counts an emoji once, the table twice.
                  if (value.trim().length > maxWalletNameLength) {
                    return 'Ce nom est trop long.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 22),

              const Text('Type de portefeuille'),
              const SizedBox(height: 8),

              DropdownButtonFormField<String>(
                initialValue: selectedType,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: context.palette.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                items: walletTypes.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(type),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      selectedType = value;
                    });
                  }
                },
              ),

              if (selectedType == 'Autre') ...[
                const SizedBox(height: 14),
                const Text('Précisez le type de portefeuille'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: customTypeController,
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

              const SizedBox(height: 22),

              const Text('Solde initial (FCFA)'),
              const SizedBox(height: 8),

              TextFormField(
                controller: balanceController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: 'Ex : 25000',
                  suffixText: 'FCFA',
                  filled: true,
                  fillColor: context.palette.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Veuillez saisir le solde initial.';
                  }

                  final amount = int.tryParse(value.trim());

                  if (amount == null || amount < 0) {
                    return 'Veuillez saisir un montant valide.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSaving ? null : _createWallet,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        const Color(0xFF93B4F5),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Créer le portefeuille',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
