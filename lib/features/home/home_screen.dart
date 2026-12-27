import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_palette.dart';
import '../../core/database/app_database.dart';
import '../../core/database/services/monthly_budget_service.dart';
import '../../core/database/services/transaction_service.dart';
import 'widgets/daily_recommendation_card.dart';
import 'widgets/debt_summary_card.dart';
import 'widgets/global_balance_card.dart';
import 'widgets/monthly_budget_card.dart';
import 'widgets/quick_action_card.dart';
import 'widgets/recent_transactions_card.dart';
import 'widgets/savings_summary_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  StreamSubscription<List<Transaction>>? _transactionSubscription;

  @override
  void initState() {
    super.initState();
    final budgetService = MonthlyBudgetService(appDatabase);
    budgetService.loadSummary();
    _transactionSubscription = TransactionService(appDatabase)
        .watchTransactions()
        .listen((_) => budgetService.loadSummary());
  }

  @override
  void dispose() {
    _transactionSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bonjour 👋',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: context.palette.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Voici votre situation financière',
                      style: TextStyle(
                        fontSize: 13,
                        color: context.palette.secondaryText,
                      ),
                    ),
                  ],
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: context.palette.surface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.notifications_none_rounded,
                    color: context.palette.text,
                    size: 25,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            const GlobalBalanceCard(),

            const SizedBox(height: 20),

            // Actions rapides
            Row(
              children: [
                Expanded(
                  child: QuickActionCard(
                    title: 'Dépense',
                    subtitle: 'Ajouter une dépense',
                    icon: Icons.arrow_upward_rounded,
                    color: context.palette.alert,
                    onTap: () {
                      context.push('/expense/new');
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: QuickActionCard(
                    title: 'Ajouter',
                    subtitle: 'Ajouter de l’argent',
                    icon: Icons.add_rounded,
                    color: context.palette.positive,
                    onTap: () => context.push('/income/new'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Budget mensuel
            const MonthlyBudgetCard(),
            const SizedBox(height: 16),
            const DailyRecommendationCard(),
            const SizedBox(height: 16),
            const SavingsSummaryCard(),
            const SizedBox(height: 16),
            const DebtSummaryCard(),
            const SizedBox(height: 16),
            const RecentTransactionsCard(),
          ],
        ),
      ),
    );
  }
}
