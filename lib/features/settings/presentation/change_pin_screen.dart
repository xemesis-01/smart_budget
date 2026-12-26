
import 'package:material_ui/material_ui.dart';

import '../../../core/security/pin_service.dart';
import '../../../app/theme/app_palette.dart';

class ChangePinScreen extends StatefulWidget {
  final VoidCallback? onPinCreated;

  const ChangePinScreen({super.key, this.onPinCreated});

  @override
  State<ChangePinScreen> createState() => _ChangePinScreenState();
}

class _ChangePinScreenState extends State<ChangePinScreen> {
  final _formKey = GlobalKey<FormState>();
  final PinService pinService = PinService();

  bool hasExistingPin = false;
  bool isCheckingPin = true;
  bool isSaving = false;

  final TextEditingController oldPinController =
      TextEditingController();

  final TextEditingController newPinController =
      TextEditingController();

  final TextEditingController confirmPinController =
      TextEditingController();

  bool hideOldPin = true;
  bool hideNewPin = true;
  bool hideConfirmPin = true;

  @override
  void initState() {
    super.initState();
    _checkExistingPin();
  }

  Future<void> _checkExistingPin() async {
    final exists = await pinService.hasPin();

    if (!mounted) return;

    setState(() {
      hasExistingPin = exists;
      isCheckingPin = false;
    });
  }

  @override
  void dispose() {
    oldPinController.dispose();
    newPinController.dispose();
    confirmPinController.dispose();
    super.dispose();
  }

  Widget _buildPinField({
    required String label,
    required TextEditingController controller,
    required bool obscureText,
    required VoidCallback onToggleVisibility,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.palette.text,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          obscureText: obscureText,
          maxLength: 4,
          validator: validator,
          style: const TextStyle(
            letterSpacing: 8,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            counterText: '',
            hintText: '••••',
            hintStyle: TextStyle(
              letterSpacing: 8,
              color: context.palette.mutedText,
            ),
            filled: true,
            fillColor: context.palette.background,
            suffixIcon: IconButton(
              onPressed: onToggleVisibility,
              icon: Icon(
                obscureText
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: context.palette.secondaryText,
              ),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: context.palette.border,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: context.palette.border,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: context.palette.accent,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  
Future<void> _validateForm() async {
  if (!_formKey.currentState!.validate()) {
    return;
  }

  if (hasExistingPin) {
    final isCorrect = await pinService.verifyPin(
      oldPinController.text,
    );

    if (!mounted) return;

    if (!isCorrect) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('L’ancien code PIN est incorrect.'),
        ),
      );
      return;
    }
  }

  if (newPinController.text != confirmPinController.text) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Les deux nouveaux codes PIN ne correspondent pas.'),
      ),
    );
    return;
  }

  try {
    await pinService.savePin(newPinController.text);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Votre code PIN a été enregistré avec succès.'),
      ),
    );

    if (widget.onPinCreated != null) {
      widget.onPinCreated!();
    } else {
      Navigator.pop(context);
    }
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Impossible d’enregistrer le code PIN.'),
      ),
    );
  }
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          hasExistingPin ? 'Modifier le code PIN' : 'Créer mon code PIN',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: context.palette.text,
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
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.palette.infoSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: context.palette.infoBorder,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      color: context.palette.accent,
                      size: 28,
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Votre code PIN doit contenir exactement 4 chiffres.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: context.palette.infoText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              if (hasExistingPin) ...[
                _buildPinField(
                  label: 'Ancien code PIN',
                  controller: oldPinController,
                  obscureText: hideOldPin,
                  onToggleVisibility: () {
                    setState(() => hideOldPin = !hideOldPin);
                  },
                  validator: (value) {
                    if (value == null || !RegExp(r'^\d{4}$').hasMatch(value)) {
                      return 'Saisissez un PIN de 4 chiffres.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 22),
              ],

              const SizedBox(height: 22),

              _buildPinField(
                label: 'Nouveau code PIN',
                controller: newPinController,
                obscureText: hideNewPin,
                onToggleVisibility: () {
                  setState(() => hideNewPin = !hideNewPin);
                },
                validator: (value) {
                  if (value == null || !RegExp(r'^\d{4}$').hasMatch(value)) {
                    return 'Saisissez un PIN de 4 chiffres.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 22),

              _buildPinField(
                label: 'Confirmer le nouveau PIN',
                controller: confirmPinController,
                obscureText: hideConfirmPin,
                onToggleVisibility: () {
                  setState(() => hideConfirmPin = !hideConfirmPin);
                },
                validator: (value) {
                  if (value == null || !RegExp(r'^\d{4}$').hasMatch(value)) {
                    return 'Confirmez le PIN avec 4 chiffres.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isCheckingPin || isSaving
                      ? null
                      : () async {
                          setState(() => isSaving = true);
                          await _validateForm();
                          if (mounted) {
                            setState(() => isSaving = false);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Confirmer le nouveau PIN',
                    style: TextStyle(
                      fontSize: 14,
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
