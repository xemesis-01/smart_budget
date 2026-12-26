import 'package:material_ui/material_ui.dart';

import '../../features/settings/presentation/lock_screen.dart';
import 'pin_service.dart';

/// Asks for the current PIN before a sensitive action.
/// Returns true only when the PIN has been validated.
Future<bool> confirmWithPin(BuildContext context) async {
  final hasPin = await PinService().hasPin();
  if (!context.mounted) return false;
  if (!hasPin) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Configurez un code PIN avant d’effectuer cette action.'),
      ),
    );
    return false;
  }

  final validated = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (pinContext) => LockScreen(
        onUnlocked: () => Navigator.of(pinContext).pop(true),
      ),
    ),
  );
  return validated == true;
}
