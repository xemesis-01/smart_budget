import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../database/app_database.dart';
import '../database/services/debt_loan_service.dart';
import '../preferences/app_preferences.dart';
import 'debt_reminder_plan.dart';

class DebtLoanNotificationService {
  DebtLoanNotificationService._();

  static final DebtLoanNotificationService instance =
      DebtLoanNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final DebtLoanService _debtLoanService = DebtLoanService(appDatabase);

  bool _initialized = false;

  /// Needs the complete database: the default one leaves out zones such as
  /// Africa/Bamako or Africa/Dakar.
  static void setLocalTimeZone(String identifier) {
    tz_data.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation(identifier));
    } on tz.LocationNotFoundException {
      // Reminders may be shifted, but notifications keep working.
      tz.setLocalLocation(tz.UTC);
    }
  }

  Future<void> initialize() async {
    if (_initialized) return;

    final timezoneInfo = await FlutterTimezone.getLocalTimezone();
    setLocalTimeZone(timezoneInfo.identifier);

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  /// Whether the system lets the app show notifications.
  Future<bool> isAllowed() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.areNotificationsEnabled() ?? true;
  }

  /// Asks for the system permission; false when it is refused.
  Future<bool> requestPermission() async {
    await initialize();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final androidGranted = await android?.requestNotificationsPermission();

    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    final iosGranted = await ios?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
    return androidGranted != false && iosGranted != false;
  }

  Future<void> showBudgetAlert({
    required int id,
    required String title,
    required String body,
  }) async {
    await initialize();
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'budget_alerts',
          'Alertes de budget',
          channelDescription: 'Dépassement du budget ou d’un plafond.',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  Future<void> _lastSync = Future.value();

  /// Runs one synchronisation at a time, so that the last one always decides.
  Future<void> syncReminders({bool requestPermission = false}) {
    final sync = _lastSync
        .catchError((_) {})
        .then((_) => _syncReminders(askPermission: requestPermission));
    _lastSync = sync;
    return sync;
  }

  Future<void> _syncReminders({required bool askPermission}) async {
    await initialize();

    if (!AppPreferencesStore.current.showDebtReminders) {
      await _plugin.cancelAll();
      return;
    }

    final dossiers = await _debtLoanService.getDossiers();
    final eligible = dossiers
        .where((dossier) =>
            dossier.dueDate != null &&
            dossier.remainingAmount > 0 &&
            !dossier.isAbandoned &&
            !dossier.isCompleted)
        .toList();

    await _plugin.cancelAll();
    if (eligible.isEmpty) return;

    if (askPermission && !await requestPermission()) return;

    for (final dossier in eligible) {
      for (final reminder in planDebtReminders(dossier, now: _localNow())) {
        await _schedule(reminder, dossier.id);
      }
    }
  }

  /// The current time in the zone of the reminders, as a plain date.
  DateTime _localNow() {
    final now = tz.TZDateTime.now(tz.local);
    return DateTime(now.year, now.month, now.day, now.hour, now.minute);
  }

  Future<void> _schedule(DebtReminder reminder, int dossierId) async {
    final date = reminder.date;
    final scheduled = tz.TZDateTime(
      tz.local, date.year, date.month, date.day, date.hour,
    );
    // The time may have been reached since the reminders were planned.
    if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) return;

    await _plugin.zonedSchedule(
      id: reminder.id,
      title: reminder.title,
      body: reminder.body,
      scheduledDate: scheduled,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: dossierId.toString(),
      matchDateTimeComponents:
          reminder.repeatsDaily ? DateTimeComponents.time : null,
    );
  }

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          'debt_loan_due_dates',
          'Rappels de dettes et prêts',
          channelDescription: 'Rappels des échéances des dossiers financiers.',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );
}
