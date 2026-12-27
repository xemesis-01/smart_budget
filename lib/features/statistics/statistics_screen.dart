import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_palette.dart';
import '../../core/database/app_database.dart';
import '../../core/database/services/savings_service.dart';
import '../../core/database/services/statistics_service.dart';
import '../../core/utils/date_format.dart';
import 'widgets/category_expenses_card.dart';
import 'widgets/financial_insight_card.dart';
import 'widgets/financial_summary_card.dart';
import 'widgets/period_comparison_card.dart';
import 'widgets/savings_evolution_card.dart';
import '../../core/utils/money_format.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  String selectedPeriod = 'Mois';
  final _statisticsService = StatisticsService(appDatabase);
  final _savingsService = SavingsService(appDatabase);
  late final Stream<int> _totalSaved =
      _savingsService.watchSummary().map((summary) => summary.totalSaved);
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
        final last = _customEnd ?? now;
        return DateTime(last.year, last.month, last.day + 1);
      default:
        return DateTime(now.year, now.month + 1);
    }
  }

  /// Start of the period just before the selected one.
  DateTime get _previousStart {
    final start = _periodStart;
    switch (selectedPeriod) {
      case 'Semaine':
        return DateTime(start.year, start.month, start.day - 7);
      case 'Année':
        return DateTime(start.year - 1);
      case 'Personnalisée':
        final days = (_periodEnd.difference(start).inHours / 24).round();
        return DateTime(start.year, start.month, start.day - days);
      default:
        return DateTime(start.year, start.month - 1);
    }
  }

  Future<void> _selectCustomPeriod() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final range = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(
        start: _customStart ?? DateTime(now.year, now.month),
        end: _customEnd ?? today,
      ),
      firstDate: DateTime(2000),
      lastDate: today,
      helpText: 'Choisir une période',
      cancelText: 'Annuler',
      confirmText: 'Valider',
      saveText: 'Valider',
    );
    if (range == null || !mounted) return;

    setState(() {
      _customStart = range.start;
      _customEnd = range.end;
      selectedPeriod = 'Personnalisée';
    });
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
      backgroundColor: context.palette.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Statistiques',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: context.palette.text,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Analyse de vos finances',
                          style: TextStyle(
                            fontSize: 15,
                            color: context.palette.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: context.palette.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: context.palette.border,
                      ),
                    ),
                    child: IconButton(
                      onPressed: _selectCustomPeriod,
                      icon: Icon(
                        Icons.calendar_month_outlined,
                        color: context.palette.text,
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
                  color: context.palette.neutralSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: context.palette.border,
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
                                : context.palette.surface,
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
                                    : context.palette.text,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              if (selectedPeriod == 'Personnalisée' && _customStart != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Du ${formatDate(_customStart!)} au ${formatDate(_customEnd!)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.palette.accent,
                  ),
                ),
              ],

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
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Impossible de charger les statistiques.',
                        style: TextStyle(color: context.palette.alert),
                      ),
                    );
                  }
                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: FinancialSummaryCard(
                              title: 'Revenus',
                              amount: summary == null
                                  ? '...'
                                  : formatFcfa(summary.income),
                              icon: Icons.trending_up,
                              color: context.palette.positive,
                              backgroundColor: context.palette.positiveSurface,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FinancialSummaryCard(
                              title: 'Dépenses',
                              amount: summary == null
                                  ? '...'
                                  : formatFcfa(summary.expenses),
                              icon: Icons.trending_down,
                              color: context.palette.alert,
                              backgroundColor: context.palette.alertSurface,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: StreamBuilder<int>(
                              stream: _totalSaved,
                              builder: (context, savingsSnapshot) =>
                                  FinancialSummaryCard(
                                title: 'Épargne totale',
                                amount: savingsSnapshot.hasError
                                    ? 'Indisponible'
                                    : savingsSnapshot.hasData
                                        ? formatFcfa(savingsSnapshot.data!)
                                        : '...',
                                icon: Icons.savings_outlined,
                                color: context.palette.accent,
                                backgroundColor: context.palette.infoSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      CategoryExpensesCard(summary: summary),
                      const SizedBox(height: 20),
                    ],
                  );
                },
              ),

              PeriodComparisonCard(
                service: _statisticsService,
                start: _periodStart,
                end: _periodEnd,
                monthlyBuckets: selectedPeriod == 'Année' ||
                    (selectedPeriod == 'Personnalisée' &&
                        _periodEnd.difference(_periodStart).inDays > 45),
              ),
              const SizedBox(height: 16),
              FinancialInsightCard(
                start: _periodStart,
                end: _periodEnd,
                previousStart: _previousStart,
              ),
              const SizedBox(height: 16),
              SavingsEvolutionCard(
                service: _savingsService,
                start: _periodStart,
                end: _periodEnd,
                monthlyBuckets: selectedPeriod == 'Année' ||
                    (selectedPeriod == 'Personnalisée' &&
                        _periodEnd.difference(_periodStart).inDays > 45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
