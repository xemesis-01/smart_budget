
import 'package:material_ui/material_ui.dart';
import '../budget/budget_renewal_screen.dart';
import '../budget/categories_screen.dart';
import '../budget/category_limits_screen.dart';
import '../budget/monthly_budget_screen.dart';
import '../wallets/wallets_screen.dart';
import '../../app/theme/app_palette.dart';

class FinancialManagementScreen extends StatelessWidget {
  const FinancialManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          'Gestion financière',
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
              'Organisez vos finances personnelles',
              style: TextStyle(
                fontSize: 14,
                color: context.palette.secondaryText,
              ),
            ),
            const SizedBox(height: 24),

            _FinancialOptionCard(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Portefeuilles',
              subtitle: 'Gérez vos différents portefeuilles',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const WalletsScreen(),
                ),
              );
            },
            ),

            const SizedBox(height: 14),

            _FinancialOptionCard(
              icon: Icons.category_outlined,
              title: 'Catégories',
              subtitle: 'Personnalisez vos catégories de dépenses',
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CategoriesScreen()));
              },
            ),

            const SizedBox(height: 14),

            _FinancialOptionCard(
              icon: Icons.pie_chart_outline_rounded,
              title: 'Budget mensuel',
              subtitle: 'Définissez votre limite de dépenses',
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const MonthlyBudgetScreen()));
              },
            ),

            const SizedBox(height: 14),

            _FinancialOptionCard(
              icon: Icons.speed_rounded,
              title: 'Limites par catégorie',
              subtitle: 'Fixez un plafond pour chaque catégorie',
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CategoryLimitsScreen()));
              },
            ),

            const SizedBox(height: 14),

            _FinancialOptionCard(
              icon: Icons.event_repeat_rounded,
              title: 'Renouvellement du budget',
              subtitle: 'Configurez le renouvellement mensuel',
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const BudgetRenewalScreen()));
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _FinancialOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _FinancialOptionCard({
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
