import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';

enum LockDelay {
  immediate(Duration.zero),
  thirtySeconds(Duration(seconds: 30)),
  oneMinute(Duration(minutes: 1)),
  fiveMinutes(Duration(minutes: 5));

  const LockDelay(this.duration);

  final Duration duration;
}

/// Preferences of this device. They are not part of the financial backups:
/// restoring one must not change the lock delay or the theme.
@immutable
class AppPreferences {
  final ThemeMode themeMode;
  final LockDelay lockDelay;
  final bool notificationsEnabled;
  final bool budgetAlerts;
  final bool debtReminders;

  const AppPreferences({
    this.themeMode = ThemeMode.system,
    this.lockDelay = LockDelay.oneMinute,
    this.notificationsEnabled = true,
    this.budgetAlerts = true,
    this.debtReminders = true,
  });

  bool get showBudgetAlerts => notificationsEnabled && budgetAlerts;
  bool get showDebtReminders => notificationsEnabled && debtReminders;

  AppPreferences copyWith({
    ThemeMode? themeMode,
    LockDelay? lockDelay,
    bool? notificationsEnabled,
    bool? budgetAlerts,
    bool? debtReminders,
  }) =>
      AppPreferences(
        themeMode: themeMode ?? this.themeMode,
        lockDelay: lockDelay ?? this.lockDelay,
        notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
        budgetAlerts: budgetAlerts ?? this.budgetAlerts,
        debtReminders: debtReminders ?? this.debtReminders,
      );

  Map<String, Object> toJson() => {
        'themeMode': themeMode.name,
        'lockDelay': lockDelay.name,
        'notificationsEnabled': notificationsEnabled,
        'budgetAlerts': budgetAlerts,
        'debtReminders': debtReminders,
      };

  /// Unknown or missing values fall back to the defaults.
  factory AppPreferences.fromJson(Map<String, dynamic> json) {
    const defaults = AppPreferences();
    return AppPreferences(
      themeMode: ThemeMode.values.asNameMap()[json['themeMode']] ??
          defaults.themeMode,
      lockDelay: LockDelay.values.asNameMap()[json['lockDelay']] ??
          defaults.lockDelay,
      notificationsEnabled: json['notificationsEnabled'] != false,
      budgetAlerts: json['budgetAlerts'] != false,
      debtReminders: json['debtReminders'] != false,
    );
  }
}

class AppPreferencesStore {
  AppPreferencesStore._();

  static const _storage = FlutterSecureStorage();
  static const _key = 'smart_budget_preferences';

  static final ValueNotifier<AppPreferences> notifier =
      ValueNotifier(const AppPreferences());

  static AppPreferences get current => notifier.value;

  static Future<void> load() async {
    final stored = await _storage.read(key: _key);
    if (stored == null) return;
    notifier.value =
        AppPreferences.fromJson(jsonDecode(stored) as Map<String, dynamic>);
  }

  /// Applies [preferences] at once, and restores the previous ones if they
  /// cannot be stored.
  static Future<void> update(AppPreferences preferences) async {
    final previous = notifier.value;
    notifier.value = preferences;
    try {
      await _storage.write(key: _key, value: jsonEncode(preferences.toJson()));
    } catch (_) {
      notifier.value = previous;
      rethrow;
    }
  }
}
