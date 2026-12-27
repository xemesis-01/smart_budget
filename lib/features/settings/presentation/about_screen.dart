
import 'package:material_ui/material_ui.dart';
import '../../../app/theme/app_palette.dart';
import 'info_page_screen.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  void _open(BuildContext context, Widget page) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => page),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          'À propos',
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
          children: [
            const SizedBox(height: 20),

            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                color: Colors.white,
                size: 46,
              ),
            ),

            const SizedBox(height: 18),

            Text(
              'Smart Budget',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w700,
                color: context.palette.text,
              ),
            ),

            const SizedBox(height: 6),

            Text(
              'Version 1.0.0',
              style: TextStyle(
                fontSize: 13,
                color: context.palette.secondaryText,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              'Gérez votre argent intelligemment.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: context.palette.secondaryText,
              ),
            ),

            const SizedBox(height: 32),

            _AboutOptionCard(
              icon: Icons.description_outlined,
              title: 'Conditions d’utilisation',
              subtitle: 'Consultez les conditions d’utilisation',
              onTap: () => _open(context, InfoPageScreen.terms),
            ),

            const SizedBox(height: 14),

            _AboutOptionCard(
              icon: Icons.privacy_tip_outlined,
              title: 'Politique de confidentialité',
              subtitle: 'Découvrez comment vos données sont protégées',
              onTap: () => _open(context, InfoPageScreen.privacy),
            ),

            const SizedBox(height: 14),

            _AboutOptionCard(
              icon: Icons.support_agent_rounded,
              title: 'Assistance',
              subtitle: 'Obtenez de l’aide sur Smart Budget',
              onTap: () => _open(context, InfoPageScreen.help),
            ),

            const SizedBox(height: 32),

            Text(
              'Smart Budget © 2026',
              style: TextStyle(
                fontSize: 12,
                color: context.palette.mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AboutOptionCard({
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
