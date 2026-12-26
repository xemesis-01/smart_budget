
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/services/wallet_service.dart';
import '../../../core/database/services/savings_service.dart';
import '../../../core/database/services/transaction_service.dart';
import '../../../core/database/services/monthly_budget_service.dart';
import '../../activities/presentation/activities_screen.dart';

import 'package:go_router/go_router.dart';
import '../../../app/theme/app_palette.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isBalanceVisible = true;
  late final WalletService _walletService = WalletService(appDatabase);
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

  String _formatFcfa(int amount) {
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return '${amount < 0 ? '-' : ''}${buffer.toString()} FCFA';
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

            // Carte du solde global
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    AppColors.primary,
                    AppColors.darkBlue,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Solde global',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _isBalanceVisible = !_isBalanceVisible;
                          });
                        },
                        icon: Icon(
                          _isBalanceVisible
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  StreamBuilder<List<WalletBalance>>(
                    stream: _walletService.watchWalletsWithBalances(),
                    builder: (context, snapshot) {
                      final totalBalance = (snapshot.data ?? const <WalletBalance>[])
                          .fold<int>(0, (total, wallet) => total + wallet.balance);

                      return Text(
                        _isBalanceVisible
                            ? (snapshot.hasError
                                ? 'Indisponible'
                                : _formatFcfa(totalBalance))
                            : '••••••••',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  InkWell(
                    onTap: () => context.push('/wallets'),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.account_balance_wallet_outlined,
                            color: Colors.white70,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Tous les portefeuilles',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Colors.white70,
                            size: 12,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Actions rapides
            Row(
              children: [
                Expanded(
                  child: _QuickAction(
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
                  child: _QuickAction(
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
            const _MonthlyBudgetCard(),
            const SizedBox(height: 16),
            const _DailyRecommendationCard(),
            const SizedBox(height: 16),
            const _SavingsSummaryCard(),
            const SizedBox(height: 16),
            const _DebtSummaryCard(),
            const SizedBox(height: 16),
            const _RecentTransactionsCard(),
          ],
        ),
      ),
    );
  }
}

// Widget des actions rapides
class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.palette.surface,
      borderRadius: BorderRadius.circular(20),
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        splashColor: color.withValues(alpha: 0.12),
        highlightColor: color.withValues(alpha: 0.05),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: context.palette.border,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 25,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: context.palette.text,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: context.palette.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Carte du budget mensuel
class _MonthlyBudgetCard extends StatelessWidget {
  const _MonthlyBudgetCard();

  String _format(int amount) {
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return '${amount < 0 ? '-' : ''}${buffer.toString()} FCFA';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MonthlyBudgetSummary>(
      valueListenable: MonthlyBudgetService.summaryNotifier,
      builder: (context, summary, _) {
        final remaining = summary.remaining;
        final exceeded = summary.exceeded;
        return InkWell(
          onTap: () => context.push('/monthly-budget'),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: context.palette.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.palette.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Budget mensuel', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: context.palette.text)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: context.palette.accent.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(10)),
                      child: Text('Ce mois', style: TextStyle(color: context.palette.accent, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('Budget total', style: TextStyle(fontSize: 13, color: context.palette.secondaryText)),
                const SizedBox(height: 5),
                Text(summary.budget == 0 ? 'À définir' : _format(summary.budget), style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: context.palette.text)),
                const SizedBox(height: 20),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(value: summary.progress, minHeight: 9, backgroundColor: context.palette.subtleBorder, valueColor: AlwaysStoppedAnimation<Color>(context.palette.accent)),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(child: _BudgetInfo(label: 'Dépensé', amount: _format(summary.spent), color: context.palette.alert)),
                    Expanded(child: _BudgetInfo(label: 'Restant', amount: _format(remaining), color: remaining < 0 ? context.palette.alert : context.palette.positive)),
                  ],
                ),
                if (summary.budget > 0 && exceeded > 0) ...[
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: context.palette.alert,
                        size: 18,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'Vous avez dépassé votre budget mensuel de ${_format(exceeded)}',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                            color: context.palette.alert,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Text(summary.budget == 0 ? 'Touchez pour définir votre budget' : 'Touchez pour modifier votre budget', style: TextStyle(fontSize: 12, color: context.palette.secondaryText)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BudgetInfo extends StatelessWidget {
  const _BudgetInfo({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final String amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: context.palette.secondaryText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          amount,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: context.palette.text,
          ),
        ),
      ],
    );
  }
}

class _DailyRecommendationCard extends StatelessWidget {
  const _DailyRecommendationCard();

  String _formatMoney(int amount) {
    final digits = amount.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return '$buffer FCFA';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MonthlyBudgetSummary>(
      valueListenable: MonthlyBudgetService.summaryNotifier,
      builder: (context, summary, _) {
        final now = DateTime.now();
        final nextMonth = DateTime(now.year, now.month + 1);
        final today = DateTime(now.year, now.month, now.day);
        final daysRemaining = nextMonth.difference(today).inDays;
        final dailyLimit = daysRemaining > 0
            ? summary.remaining ~/ daysRemaining
            : 0;

        String message;
        String? amountLabel;
        Color accentColor = context.palette.accent;
        IconData icon = Icons.lightbulb_outline_rounded;

        if (summary.budget <= 0) {
          message = 'Définissez votre budget mensuel pour recevoir un conseil quotidien adapté à vos dépenses.';
        } else if (summary.exceeded > 0) {
          message = 'Votre budget est dépassé. Évitez les dépenses non essentielles jusqu’à la fin du mois.';
          amountLabel = 'Dépassement : ${_formatMoney(summary.exceeded)}';
          accentColor = context.palette.alert;
          icon = Icons.warning_amber_rounded;
        } else if (summary.remaining == 0) {
          message = 'Vous avez utilisé tout votre budget mensuel. Évitez les dépenses supplémentaires.';
          amountLabel = 'Budget restant : 0 FCFA';
          accentColor = context.palette.alert;
          icon = Icons.info_outline_rounded;
        } else {
          message = 'Pour respecter votre budget, essayez de ne pas dépasser ce montant aujourd’hui. Le conseil sera recalculé après chaque dépense.';
          amountLabel = 'À dépenser au maximum aujourd’hui : ${_formatMoney(dailyLimit)}';
        }

        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: context.palette.infoSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: context.palette.infoBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: context.palette.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Conseil du jour',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: context.palette.infoText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (amountLabel != null) ...[
                      Text(
                        amountLabel,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: accentColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      message,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: context.palette.bodyText,
                      ),
                    ),
                    if (summary.budget > 0 && summary.exceeded == 0 && summary.remaining > 0) ...[
                      const SizedBox(height: 5),
                      Text(
                        '$daysRemaining jour(s) restant(s), aujourd’hui inclus.',
                        style: TextStyle(
                          fontSize: 11,
                          color: context.palette.secondaryText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
class _SavingsSummaryCard extends StatelessWidget {
  const _SavingsSummaryCard();

  String _formatMoney(int amount) {
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return '${amount < 0 ? '-' : ''}${buffer.toString()} FCFA';
  }

  @override
  Widget build(BuildContext context) {
    final savingsService = SavingsService(appDatabase);

    return StreamBuilder<SavingsSummary>(
      stream: savingsService.watchSummary(),
      builder: (context, snapshot) {
        final summary = snapshot.data;
        final totalSaved = summary?.totalSaved ?? 0;
        final progress = summary == null || summary.totalTarget == 0
            ? 0.0
            : (summary.totalSaved / summary.totalTarget).clamp(0.0, 1.0).toDouble();
        final progressPercent = summary?.progressPercent ?? 0;

        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: context.palette.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () => context.go('/savings'),
                borderRadius: BorderRadius.circular(12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: context.palette.positiveSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.savings_outlined,
                        color: context.palette.positive,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Mon épargne',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: context.palette.text,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: context.palette.secondaryText,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Total épargné',
                style: TextStyle(
                  fontSize: 13,
                  color: context.palette.secondaryText,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                snapshot.hasError ? 'Indisponible' : _formatMoney(totalSaved),
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: context.palette.text,
                ),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: context.palette.subtleBorder,
                  valueColor: AlwaysStoppedAnimation(
                    context.palette.positive,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${summary?.activeGoals ?? 0} objectif(s) actif(s)',
                    style: TextStyle(
                      fontSize: 12,
                      color: context.palette.secondaryText,
                    ),
                  ),
                  Text(
                    '${summary?.completedGoals ?? 0} atteint(s) • $progressPercent %',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: context.palette.positive,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => context.go('/savings'),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Voir mes objectifs'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DebtSummaryCard extends StatelessWidget {
  const _DebtSummaryCard();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push('/debts-loans'),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: context.palette.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.palette.warningSurface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.handshake_outlined,
                      color: Color(0xFFEA580C),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Dettes et prêts',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: context.palette.text,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: context.palette.secondaryText,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _DebtInfo(
                label: 'À rembourser',
                amount: 'Voir les dossiers',
                color: context.palette.alert,
                icon: Icons.arrow_upward_rounded,
              ),
              const SizedBox(height: 16),
              Divider(color: context.palette.subtleBorder),
              const SizedBox(height: 16),
              _DebtInfo(
                label: 'À recevoir',
                amount: 'Voir les dossiers',
                color: context.palette.positive,
                icon: Icons.arrow_downward_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DebtInfo extends StatelessWidget {
  final String label;
  final String amount;
  final Color color;
  final IconData icon;

  const _DebtInfo({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: context.palette.secondaryText,
            ),
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
class _RecentTransactionsCard extends StatelessWidget {
  const _RecentTransactionsCard();

  String _formatAmount(int amount) {
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  Future<void> _showDetails(BuildContext context, Transaction transaction) async {
    final wallet = await (appDatabase.select(appDatabase.wallets)
          ..where((item) => item.id.equals(transaction.walletId)))
        .getSingleOrNull();
    if (!context.mounted) return;
    final isIncome = transaction.type == 'income';
    final isExpense = transaction.type == 'expense';
    final title = (transaction.description ?? '').trim().isNotEmpty
        ? transaction.description!.trim()
        : isIncome
            ? 'Entrée d’argent'
            : isExpense
                ? 'Dépense'
                : 'Opération';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => ActivityDetailsSheet(
        title: title,
        category: isIncome
            ? 'Entrée'
            : isExpense
                ? 'Dépense'
                : transaction.type,
        date: _formatDate(transaction.date),
        amount: _formatAmount(transaction.amount),
        isIncome: isIncome,
        walletName: wallet?.name ?? 'Portefeuille introuvable',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final transactionService = TransactionService(appDatabase);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: context.palette.border,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Transactions récentes',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: context.palette.text,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/activities'),
                child: Text(
                  'Voir tout',
                  style: TextStyle(
                    color: context.palette.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          StreamBuilder<List<Transaction>>(
            stream: transactionService.watchTransactions(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text('Impossible de charger les transactions.'),
                  ),
                );
              }

              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final transactions = snapshot.data!.take(3).toList();

              if (transactions.isEmpty) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 38,
                          color: context.palette.secondaryText,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Aucune transaction pour le moment',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.palette.text,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Vos dernières opérations apparaîtront ici.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.palette.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Column(
                children: transactions.map((transaction) {
                  final isIncome = transaction.type == 'income';
                  final isExpense = transaction.type == 'expense';
                  final title =
                      (transaction.description ?? '').trim().isNotEmpty
                          ? transaction.description!.trim()
                          : isIncome
                              ? 'Entrée d’argent'
                              : isExpense
                                  ? 'Dépense'
                                  : 'Opération';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ActivityTransactionTile(
                      icon: isIncome
                          ? Icons.south_west_rounded
                          : isExpense
                              ? Icons.north_east_rounded
                              : Icons.swap_horiz_rounded,
                      title: title,
                      category: isIncome
                          ? 'Entrée'
                          : isExpense
                              ? 'Dépense'
                              : transaction.type,
                      date: _formatDate(transaction.date),
                      amount: _formatAmount(transaction.amount),
                      isIncome: isIncome,
                      onTap: () => _showDetails(context, transaction),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
