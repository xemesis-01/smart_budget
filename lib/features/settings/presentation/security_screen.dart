
import 'package:material_ui/material_ui.dart';

import '../../../core/preferences/app_preferences.dart';
import 'change_pin_screen.dart';
import '../../../app/theme/app_palette.dart';

class SecurityScreen extends StatefulWidget {
  const SecurityScreen({super.key});

  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
  Future<void> _setLockDelay(LockDelay delay) async {
    try {
      final saving = AppPreferencesStore.update(
        AppPreferencesStore.current.copyWith(lockDelay: delay),
      );
      setState(() {});
      await saving;
    } catch (_) {
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’enregistrer ce délai.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          'Sécurité',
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
              'Protégez vos données financières',
              style: TextStyle(
                fontSize: 14,
                color: context.palette.secondaryText,
              ),
            ),
            const SizedBox(height: 24),

            _SecurityCard(
              icon: Icons.lock_outline_rounded,
              title: 'Code PIN',
              subtitle: 'Modifier votre code PIN',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ChangePinScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 14),

            Container(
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
                      Icons.timer_outlined,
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
                          'Verrouillage automatique',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.palette.text,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Délai avant le verrouillage',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.palette.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  DropdownButton<LockDelay>(
                    value: AppPreferencesStore.current.lockDelay,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(
                        value: LockDelay.immediate,
                        child: Text('Immédiat'),
                      ),
                      DropdownMenuItem(
                        value: LockDelay.thirtySeconds,
                        child: Text('30 s'),
                      ),
                      DropdownMenuItem(
                        value: LockDelay.oneMinute,
                        child: Text('1 min'),
                      ),
                      DropdownMenuItem(
                        value: LockDelay.fiveMinutes,
                        child: Text('5 min'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) _setLockDelay(value);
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

class _SecurityCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SecurityCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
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
            Icon(
              Icons.chevron_right_rounded,
              color: context.palette.mutedText,
            ),
          ],
        ),
      ),
    );
  }
}
