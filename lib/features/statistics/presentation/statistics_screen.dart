
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/statistics_service.dart';
import '../../../core/database/services/savings_service.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  String selectedPeriod = 'Mois';
  final _statisticsService = StatisticsService(appDatabase);
  final _savingsService = SavingsService(appDatabase);
  late final Future<int> _totalSavedFuture = _savingsService.getTotalSaved();
  DateTime? _customStart;
  DateTime? _customEnd;

  DateTime get _periodStart {
    final now = DateTime.now();
    switch (selectedPeriod) {
      case 'Semaine':
        final today = DateTime(now.year, now.month, now.day);
        return today.subtract(Duration(days: today.weekday - 1));
      case 'Année':
        return DateTime(now.year);
      case 'Personnalisée':
        return _customStart ?? DateTime(now.year, now.month);
      default:
        return DateTime(now.year, now.month);
    }
  }

  DateTime get _periodEnd {
    final now = DateTime.now();
    switch (selectedPeriod) {
      case 'Semaine':
        final today = DateTime(now.year, now.month, now.day);
        return today.subtract(Duration(days: today.weekday - 1))
            .add(const Duration(days: 7));
      case 'Année':
        return DateTime(now.year + 1);
      case 'Personnalisée':
        return (_customEnd ?? DateTime(now.year, now.month + 1, 0))
            .add(const Duration(days: 1));
      default:
        return DateTime(now.year, now.month + 1);
    }
  }

  Future<void> _selectCustomPeriod() async {
    final now = DateTime.now();
    final start = await showDatePicker(
      context: context,
      initialDate: _customStart ?? DateTime(now.year, now.month),
      firstDate: DateTime(2000),
      lastDate: now,
      helpText: 'Date de début',
      cancelText: 'Annuler',
      confirmText: 'Suivant',
    );
    if (start == null || !mounted) return;

    final end = await showDatePicker(
      context: context,
      initialDate: _customEnd != null && !_customEnd!.isBefore(start)
          ? _customEnd!
          : start,
      firstDate: start,
      lastDate: now,
      helpText: 'Date de fin',
      cancelText: 'Annuler',
      confirmText: 'Valider',
    );
    if (end == null || !mounted) return;

    if (end.isBefore(start)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La date de fin doit être après la date de début.'),
        ),
      );
      return;
    }

    setState(() {
      _customStart = start;
      _customEnd = end;
      selectedPeriod = 'Personnalisée';
    });
  }

  String _formatFcfa(int amount) {
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return '${amount < 0 ? '-' : ''}${buffer.toString()} FCFA';
  }

  final List<String> periods = [
    'Semaine',
    'Mois',
    'Année',
    'Personnalisée',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Statistiques',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF172033),
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Analyse de vos finances',
                          style: TextStyle(
                            fontSize: 15,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFD8E1ED),
                      ),
                    ),
                    child: IconButton(
                      onPressed: _selectCustomPeriod,
                      icon: const Icon(
                        Icons.calendar_month_outlined,
                        color: Color(0xFF172033),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // Sélecteur de période
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFD8E1ED),
                  ),
                ),
                child: Row(
                  children: periods.map((period) {
                    final isSelected = selectedPeriod == period;

                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          if (period == 'Personnalisée') {
                            _selectCustomPeriod();
                          } else {
                            setState(() => selectedPeriod = period);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 13,
                            horizontal: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF2563EB)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              period,
                              maxLines: 1,
                              softWrap: false,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? Colors.white
                                    : const Color(0xFF172033),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                            ),

              const SizedBox(height: 20),

              // Résumé financier
              StreamBuilder<StatisticsSummary>(
                stream: _statisticsService.watchSummary(
                  start: _periodStart,
                  end: _periodEnd,
                ),
                builder: (context, snapshot) {
                  final summary = snapshot.data;
                  if (snapshot.hasError) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Impossible de charger les statistiques.',
                        style: TextStyle(color: Color(0xFFDC2626)),
                      ),
                    );
                  }
                  return Column(
                    children: [
              Row(
                children: [
                  Expanded(
                    child: _FinancialSummaryCard(
                      title: 'Revenus',
                      amount: summary == null
                          ? '...'
                          : _formatFcfa(summary.income),
                      icon: Icons.trending_up,
                      color: const Color(0xFF16A34A),
                      backgroundColor: const Color(0xFFDCFCE7),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _FinancialSummaryCard(
                      title: 'Dépenses',
                      amount: summary == null
                          ? '...'
                          : _formatFcfa(summary.expenses),
                      icon: Icons.trending_down,
                      color: const Color(0xFFDC2626),
                      backgroundColor: const Color(0xFFFEE2E2),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FutureBuilder<int>(
                      future: _totalSavedFuture,
                      builder: (context, savingsSnapshot) =>
                          _FinancialSummaryCard(
                        title: 'Épargne totale',
                        amount: savingsSnapshot.hasError
                            ? 'Indisponible'
                            : savingsSnapshot.hasData
                                ? _formatFcfa(savingsSnapshot.data!)
                                : '...',
                        icon: Icons.savings_outlined,
                        color: const Color(0xFF2563EB),
                        backgroundColor: const Color(0xFFDBEAFE),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Répartition des dépenses
              _CategoryExpensesCard(summary: summary),
              const SizedBox(height: 20),
                    ],
                  );
                },
              ),

              _SixMonthComparisonCard(),
              const SizedBox(height: 16),
              _FinancialInsightCard(),
              const SizedBox(height: 16),
              _SavingsEvolutionCard(),
            ],
          ),
        ),
      ),
    );
  }
}
class _FinancialSummaryCard extends StatelessWidget {
  final String title;
  final String amount;
  final IconData icon;
  final Color color;
  final Color backgroundColor;

  const _FinancialSummaryCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD8E1ED),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: color,
              size: 18,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
String _formatCategoryTotal(int amount) {
  final digits = amount.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
    buffer.write(digits[i]);
  }
  return '${buffer.toString()} FCFA';
}

class _CategoryExpensesCard extends StatelessWidget {
  final StatisticsSummary? summary;

  const _CategoryExpensesCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFD8E1ED),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dépenses par catégorie',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(0xFF172033),
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Répartition de vos dépenses',
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 24),

          Center(
            child: SizedBox(
              width: 170,
              height: 170,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const SizedBox(
                    width: 170,
                    height: 170,
                    child: CircularProgressIndicator(
                      value: 0,
                      strokeWidth: 18,
                      backgroundColor: Color(0xFFE2E8F0),
                      valueColor: AlwaysStoppedAnimation(
                        Color(0xFF2563EB),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        summary == null
                          ? '...'
                          : _formatCategoryTotal(summary!.expenses),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF172033),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Total dépensé',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 22),

          Center(
            child: Text(
              summary == null
                  ? 'Chargement des dépenses...'
                  : summary!.expensesByCategory.isEmpty
                      ? 'Aucune dépense enregistrée pour cette période.'
                      : summary!.expensesByCategory
                          .map((item) =>
                              '${item.category} : ${_formatCategoryTotal(item.amount)}')
                          .join('  •  '),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.6,
                color: Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
class _SixMonthComparisonCard extends StatelessWidget {
  const _SixMonthComparisonCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFD8E1ED),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Revenus et dépenses',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(0xFF172033),
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Comparaison sur les 6 derniers mois',
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 20),
          const Row(
            children: [
              _ChartLegend(
                color: Color(0xFF2563EB),
                label: 'Revenus',
              ),
              SizedBox(width: 20),
              _ChartLegend(
                color: Color(0xFFDC2626),
                label: 'Dépenses',
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
  height: 130,
  width: double.infinity,
  decoration: BoxDecoration(
    color: const Color(0xFFF8FAFC),
    borderRadius: BorderRadius.circular(12),
  ),
  child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      const Icon(
        Icons.bar_chart_rounded,
        size: 32,
        color: Color(0xFF94A3B8),
      ),
      const SizedBox(height: 8),
      const Text(
        'Aucune donnée disponible pour le moment.',
        style: TextStyle(
          fontSize: 12,
          color: Color(0xFF64748B),
        ),
      ),
    ],
  ),
),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'Les données apparaîtront après vos premières opérations.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartLegend extends StatelessWidget {
  final Color color;
  final String label;

  const _ChartLegend({
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}
class _FinancialInsightCard extends StatelessWidget {
  const _FinancialInsightCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFBFDBFE),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.lightbulb_outline_rounded,
                color: Color(0xFF2563EB),
                size: 22,
              ),
              const SizedBox(width: 10),
              const Text(
                'Bilan financier intelligent',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF172033),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Vos conseils personnalisés apparaîtront ici '
            'après vos premières opérations.',
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }
}
class _SavingsEvolutionCard extends StatelessWidget {
  const _SavingsEvolutionCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFD8E1ED),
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
          const Text(
            'Évolution de votre épargne',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF172033),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Suivez la progression de vos économies',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            height: 130,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.savings_outlined,
                  size: 32,
                  color: Color(0xFF94A3B8),
                ),
                SizedBox(height: 8),
                Text(
                  'Aucune donnée d’épargne disponible.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}