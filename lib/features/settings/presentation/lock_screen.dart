
import 'package:material_ui/material_ui.dart';
import '../../../core/security/pin_service.dart';
import '../../../app/theme/app_palette.dart';

class LockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;

  const LockScreen({
    super.key,
    required this.onUnlocked,
  });

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final PinService pinService = PinService();

  String enteredPin = '';
  String? errorMessage;
  bool isVerifying = false;

  Future<void> _verifyPin() async {
    if (enteredPin.length != 4 || isVerifying) return;

    setState(() {
      isVerifying = true;
      errorMessage = null;
    });

    try {
      final isCorrect = await pinService.verifyPin(enteredPin);

      if (!mounted) return;

      if (isCorrect) {
        widget.onUnlocked();
      } else {
        setState(() {
          enteredPin = '';
          errorMessage = 'Code PIN incorrect. Réessayez.';
        });
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        enteredPin = '';
        errorMessage = 'Impossible de vérifier le code PIN.';
      });
    }

    if (mounted) {
      setState(() => isVerifying = false);
    }
  }

  void _addDigit(String digit) {
    if (enteredPin.length >= 4 || isVerifying) return;

    setState(() {
      enteredPin += digit;
      errorMessage = null;
    });

    if (enteredPin.length == 4) {
      _verifyPin();
    }
  }

  void _deleteDigit() {
    if (enteredPin.isEmpty || isVerifying) return;

    setState(() {
      enteredPin = enteredPin.substring(
        0,
        enteredPin.length - 1,
      );
      errorMessage = null;
    });
  }

  Widget _buildKey(String value) {
    return InkWell(
      onTap: value == 'delete'
          ? _deleteDigit
          : value.isEmpty
              ? null
              : () => _addDigit(value),
      borderRadius: BorderRadius.circular(50),
      child: Container(
        width: 68,
        height: 68,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.palette.neutralSurface,
          shape: BoxShape.circle,
        ),
        child: value == 'delete'
            ? Icon(
                Icons.backspace_outlined,
                color: context.palette.text,
                size: 24,
              )
            : Text(
                value,
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w600,
                  color: context.palette.text,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.account_balance_wallet_rounded,
                  color: context.palette.accent,
                  size: 58,
                ),
                const SizedBox(height: 20),

                Text(
                  'Smart Budget',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w700,
                    color: context.palette.text,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  'Saisissez votre code PIN pour continuer',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: context.palette.secondaryText,
                  ),
                ),

                const SizedBox(height: 32),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    4,
                    (index) => Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 10,
                      ),
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index < enteredPin.length
                            ? const Color(0xFF2563EB)
                            : context.palette.track,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                if (errorMessage != null)
                  Text(
                    errorMessage!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: context.palette.alert,
                      fontSize: 13,
                    ),
                  ),

                const SizedBox(height: 24),

                SizedBox(
                  width: 280,
                  child: GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 3,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 20,
                    children: [
                      ...List.generate(
                        9,
                        (index) => _buildKey('${index + 1}'),
                      ),
                      const SizedBox.shrink(),
                      _buildKey('0'),
                      _buildKey('delete'),
                    ],
                  ),
                ),

                if (isVerifying) ...[
                  const SizedBox(height: 20),
                  const CircularProgressIndicator(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
