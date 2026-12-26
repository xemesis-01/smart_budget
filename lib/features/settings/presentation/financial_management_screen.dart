
import 'package:material_ui/material_ui.dart';
import 'budget_renewal_screen.dart';
import 'categories_screen.dart';
import 'category_limits_screen.dart';
import 'monthly_budget_screen.dart';
import 'wallets_screen.dart';

class FinancialManagementScreen extends StatelessWidget {
  const FinancialManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Gestion financière',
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
              'Organisez vos finances personnelles',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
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
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFD8E1ED),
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
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}
