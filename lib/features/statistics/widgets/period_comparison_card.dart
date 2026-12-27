import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/database/services/statistics_service.dart';
import '../../../core/utils/money_format.dart';

class PeriodComparisonCard extends StatelessWidget {
  final StatisticsService service;
  final DateTime start;
  final DateTime end;
  final bool monthlyBuckets;

  const PeriodComparisonCard({
    super.key,
    required this.service,
    required this.start,
    required this.end,
    required this.monthlyBuckets,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<PeriodComparisonPoint>>(
      stream: service.watchComparison(
        start: start,
        end: end,
        monthlyBuckets: monthlyBuckets,
      ),
      builder: (context, snapshot) {
        final points = snapshot.data ?? const <PeriodComparisonPoint>[];
        final maxValue = points.fold<int>(0, (current, point) {
          final pointMax = point.income > point.expenses
              ? point.income
              : point.expenses;
          return pointMax > current ? pointMax : current;
        });

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: context.palette.border),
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
              Text(
                'Revenus et dépenses',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: context.palette.text,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                monthlyBuckets
                    ? 'Comparaison par mois'
                    : 'Comparaison par jour',
                style: TextStyle(
                  fontSize: 13,
                  color: context.palette.secondaryText,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _ChartLegend(color: context.palette.accent, label: 'Revenus'),
                  SizedBox(width: 20),
                  _ChartLegend(color: context.palette.alert, label: 'Dépenses'),
                ],
              ),
              const SizedBox(height: 20),
              if (snapshot.hasError)
                SizedBox(
                  height: 130,
                  child: Center(
                    child: Text(
                      'Impossible de charger la comparaison.',
                      style: TextStyle(color: context.palette.alert),
                    ),
                  ),
                )
              else if (!snapshot.hasData)
                const SizedBox(
                  height: 130,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (maxValue == 0)
                Container(
                  height: 130,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: context.palette.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      'Aucun revenu ou dépense sur cette période.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.palette.secondaryText,
                      ),
                    ),
                  ),
                )
              else
                SizedBox(
                  height: 160,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: List.generate(points.length, (index) {
                      final point = points[index];
                      final incomeHeight =
                          point.income / maxValue * 112;
                      final expenseHeight =
                          point.expenses / maxValue * 112;
                      final showLabel = points.length <= 12 ||
                          index == 0 ||
                          index == points.length - 1 ||
                          index % 5 == 0;
                      final isDense = points.length > 20;
                      final barWidth = isDense
                          ? 2.5
                          : points.length > 12
                              ? 5.0
                              : 9.0;

                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: isDense ? 0 : 1),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Container(
                                      width: barWidth,
                                      height: incomeHeight.clamp(0.0, 112.0).toDouble(),
                                      decoration: BoxDecoration(
                                        color: context.palette.accent,
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                    SizedBox(width: isDense ? 1 : 2),
                                    Container(
                                      width: barWidth,
                                      height: expenseHeight.clamp(0.0, 112.0).toDouble(),
                                      decoration: BoxDecoration(
                                        color: context.palette.alert,
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 7),
                              SizedBox(
                                height: 15,
                                child: Text(
                                  showLabel ? point.label : '',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: context.palette.secondaryText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              if (maxValue > 0) ...[
                const SizedBox(height: 12),
                Text(
                  'Total des revenus : ${formatFcfa(points.fold<int>(0, (sum, point) => sum + point.income))}',
                  style: TextStyle(
                    fontSize: 12,
                    color: context.palette.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Total des dépenses : ${formatFcfa(points.fold<int>(0, (sum, point) => sum + point.expenses))}',
                  style: TextStyle(
                    fontSize: 12,
                    color: context.palette.alert,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ChartLegend extends StatelessWidget {
  final Color color;
  final String label;
  const _ChartLegend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(children: [
    Container(width: 9, height: 9,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 6),
    Text(label, style: TextStyle(fontSize: 12, color: context.palette.secondaryText)),
  ]);
}
