import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/notifications/debt_loan_notification_service.dart';
import 'core/preferences/app_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await AppPreferencesStore.load();
  } catch (_) {
    // Unreadable preferences must not prevent startup: defaults apply.
  }

  try {
    await DebtLoanNotificationService.instance.initialize();
    await DebtLoanNotificationService.instance.syncReminders();
  } catch (_) {
    // Notifications must never prevent the app from starting.
  }

  runApp(const SmartBudgetApp());
}
