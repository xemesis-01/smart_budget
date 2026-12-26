
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/notifications/debt_loan_notification_service.dart';
import '../../../core/preferences/app_preferences.dart';

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  /// False when Android blocks the notifications of the app.
  bool _allowed = true;

  AppPreferences get _preferences => AppPreferencesStore.current;

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    try {
      final allowed = await DebtLoanNotificationService.instance.isAllowed();
      if (mounted) setState(() => _allowed = allowed);
    } catch (_) {
      // Without an answer, no warning is shown.
    }
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _save(AppPreferences preferences) async {
    try {
      final saving = AppPreferencesStore.update(preferences);
      setState(() {});
      await saving;
      return true;
    } catch (_) {
      if (mounted) setState(() {});
      _message('Impossible d’enregistrer cette préférence.');
      return false;
    }
  }

  Future<void> _saveNotifications(
    AppPreferences preferences, {
    required bool enabling,
  }) async {
    if (!await _save(preferences)) return;
    if (enabling) await _authorize();
    try {
      await DebtLoanNotificationService.instance.syncReminders();
    } catch (_) {
      _message('Impossible de mettre à jour les rappels.');
    }
  }

  Future<void> _authorize() async {
    try {
      final allowed =
          await DebtLoanNotificationService.instance.requestPermission();
      if (mounted) setState(() => _allowed = allowed);
      if (!allowed) {
        _message(
          'Notifications bloquées. Autorisez-les dans les réglages Android de Smart Budget.',
        );
      }
    } catch (_) {
      _message('Impossible de demander l’autorisation.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          'Préférences',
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Personnalisez votre expérience',
              style: TextStyle(
                fontSize: 14,
                color: context.palette.secondaryText,
              ),
            ),
            const SizedBox(height: 24),

            _PreferenceCard(
              icon: Icons.palette_outlined,
              title: 'Apparence',
              subtitle: 'Choisissez le thème de l’application',
              child: DropdownButton<ThemeMode>(
                value: _preferences.themeMode,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(
                    value: ThemeMode.system,
                    child: Text('Système'),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.light,
                    child: Text('Clair'),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.dark,
                    child: Text('Sombre'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    _save(_preferences.copyWith(themeMode: value));
                  }
                },
              ),
            ),

            const SizedBox(height: 16),

            _PreferenceCard(
              icon: Icons.language_rounded,
              title: 'Langue',
              subtitle: 'Langue de l’application',
              child: Text(
                'Français',
                style: TextStyle(
                  color: context.palette.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const SizedBox(height: 24),

            Text(
              'Notifications',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: context.palette.text,
              ),
            ),
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: context.palette.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: context.palette.border,
                ),
              ),
              child: Column(
                children: [
                  _NotificationOption(
                    title: 'Toutes les notifications',
                    subtitle: 'Activer ou désactiver les alertes',
                    value: _preferences.notificationsEnabled,
                    onChanged: (value) => _saveNotifications(
                      _preferences.copyWith(notificationsEnabled: value),
                      enabling: value,
                    ),
                  ),
                  const Divider(height: 1),
                  _NotificationOption(
                    title: 'Budget',
                    subtitle: 'Dépassement du budget ou d’un plafond',
                    value: _preferences.showBudgetAlerts,
                    enabled: _preferences.notificationsEnabled,
                    onChanged: (value) => _saveNotifications(
                      _preferences.copyWith(budgetAlerts: value),
                      enabling: value,
                    ),
                  ),
                  const Divider(height: 1),
                  _NotificationOption(
                    title: 'Dettes et prêts',
                    subtitle: 'Rappels des échéances et des retards',
                    value: _preferences.showDebtReminders,
                    enabled: _preferences.notificationsEnabled,
                    onChanged: (value) => _saveNotifications(
                      _preferences.copyWith(debtReminders: value),
                      enabling: value,
                    ),
                  ),
                  if (_preferences.notificationsEnabled && !_allowed) ...[
                    const Divider(height: 1),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Android bloque les notifications de Smart Budget.',
                            style: TextStyle(
                              fontSize: 12,
                              color: context.palette.alert,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _authorize,
                          child: const Text('Autoriser'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreferenceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  const _PreferenceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: context.palette.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: context.palette.infoSurface,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: context.palette.accent,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.palette.text,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: context.palette.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _NotificationOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const _NotificationOption({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: context.palette.text,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 11,
          color: context.palette.secondaryText,
        ),
      ),
      trailing: Switch(
        value: value,
        activeTrackColor: const Color(0xFF2563EB),
        onChanged: enabled ? onChanged : null,
      ),
    );
  }
}
