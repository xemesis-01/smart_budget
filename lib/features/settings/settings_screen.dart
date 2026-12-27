
import 'package:material_ui/material_ui.dart';

import 'about_screen.dart';
import '../backup/backup_screen.dart';
import '../backup/export_screen.dart';
import 'financial_management_screen.dart';
import 'preferences_screen.dart';
import '../security/security_screen.dart';
import '../../app/theme/app_palette.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          'Paramètres',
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
              'Personnalisez votre application',
              style: TextStyle(
                fontSize: 14,
                color: context.palette.secondaryText,
              ),
            ),
            const SizedBox(height: 24),

            _SettingsSection(
              icon: Icons.shield_outlined,
              title: 'Sécurité',
              subtitle: 'Code PIN et verrouillage',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SecurityScreen(),
                  ),
                );
              },
            ),

            _SettingsSection(
              icon: Icons.tune_rounded,
              title: 'Préférences',
              subtitle: 'Thème, langue et notifications',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PreferencesScreen(),
                  ),
                );
              },
            ),

            _SettingsSection(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Gestion financière',
              subtitle: 'Portefeuilles, catégories et budgets',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const FinancialManagementScreen(),
                  ),
                );
              },
            ),

            _SettingsSection(
              icon: Icons.backup_outlined,
              title: 'Sauvegarde et restauration',
              subtitle: 'Protégez et restaurez vos données',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const BackupScreen(),
                  ),
                );
              },
            ),

            _SettingsSection(
              icon: Icons.file_download_outlined,
              title: 'Exportation des données',
              subtitle: 'PDF, Excel et CSV',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ExportScreen(),
                  ),
                );
              },
            ),

            _SettingsSection(
              icon: Icons.info_outline_rounded,
              title: 'À propos',
              subtitle: 'Informations sur Smart Budget',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AboutScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsSection({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      child: InkWell(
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
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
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
                  size: 23,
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
      ),
    );
  }
}
