
import 'package:material_ui/material_ui.dart';

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  String selectedTheme = 'Système';
  bool notificationsEnabled = true;
  bool budgetNotifications = true;
  bool transactionNotifications = true;
  bool savingsNotifications = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Préférences',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xFF172033),
          ),
        ),
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Personnalisez votre expérience',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 24),

            _PreferenceCard(
              icon: Icons.palette_outlined,
              title: 'Apparence',
              subtitle: 'Choisissez le thème de l’application',
              child: DropdownButton<String>(
                value: selectedTheme,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(
                    value: 'Système',
                    child: Text('Système'),
                  ),
                  DropdownMenuItem(
                    value: 'Clair',
                    child: Text('Clair'),
                  ),
                  DropdownMenuItem(
                    value: 'Sombre',
                    child: Text('Sombre'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => selectedTheme = value);
                  }
                },
              ),
            ),

            const SizedBox(height: 16),

            const _PreferenceCard(
              icon: Icons.language_rounded,
              title: 'Langue',
              subtitle: 'Langue de l’application',
              child: Text(
                'Français',
                style: TextStyle(
                  color: Color(0xFF2563EB),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Notifications',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF172033),
              ),
            ),
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFD8E1ED),
                ),
              ),
              child: Column(
                children: [
                  _NotificationOption(
                    title: 'Toutes les notifications',
                    subtitle: 'Activer ou désactiver les alertes',
                    value: notificationsEnabled,
                    onChanged: (value) {
                      setState(() {
                        notificationsEnabled = value;
                        budgetNotifications = value;
                        transactionNotifications = value;
                        savingsNotifications = value;
                      });
                    },
                  ),
                  const Divider(height: 1),
                  _NotificationOption(
                    title: 'Budget',
                    subtitle: 'Alertes de suivi du budget',
                    value: budgetNotifications,
                    enabled: notificationsEnabled,
                    onChanged: (value) {
                      setState(() => budgetNotifications = value);
                    },
                  ),
                  const Divider(height: 1),
                  _NotificationOption(
                    title: 'Transactions',
                    subtitle: 'Rappels et confirmations',
                    value: transactionNotifications,
                    enabled: notificationsEnabled,
                    onChanged: (value) {
                      setState(() => transactionNotifications = value);
                    },
                  ),
                  const Divider(height: 1),
                  _NotificationOption(
                    title: 'Épargne',
                    subtitle: 'Suivi de vos objectifs',
                    value: savingsNotifications,
                    enabled: notificationsEnabled,
                    onChanged: (value) {
                      setState(() => savingsNotifications = value);
                    },
                  ),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFD8E1ED),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF2563EB),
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
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF172033),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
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
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF172033),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontSize: 11,
          color: Color(0xFF64748B),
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
