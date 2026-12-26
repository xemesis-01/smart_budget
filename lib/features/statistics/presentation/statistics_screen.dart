
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/statistics_service.dart';
import '../../../core/database/services/savings_service.dart';
import '../../../app/theme/app_palette.dart';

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
                            child: _FinancialSummaryCard(
                              title: 'Revenus',
                              amount: summary == null
                                  ? '...'
                                  : _formatFcfa(summary.income),
                              icon: Icons.trending_up,
                              color: context.palette.positive,
                              backgroundColor: context.palette.positiveSurface,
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
                              color: context.palette.alert,
                              backgroundColor: context.palette.alertSurface,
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
                                color: context.palette.accent,
                                backgroundColor: context.palette.infoSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _CategoryExpensesCard(summary: summary),
                      const SizedBox(height: 20),
                    ],
                  );
                },
              ),

              _PeriodComparisonCard(
                service: _statisticsService,
                start: _periodStart,
                end: _periodEnd,
                monthlyBuckets: selectedPeriod == 'Année' ||
                    (selectedPeriod == 'Personnalisée' &&
                        _periodEnd.difference(_periodStart).inDays > 45),
              ),
              const SizedBox(height: 16),
              _FinancialInsightCard(),
              const SizedBox(height: 16),
              _SavingsEvolutionCard(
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
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(16),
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
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: context.palette.secondaryText,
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

class _CategoryExpensesCard extends StatefulWidget {
  final StatisticsSummary? summary;
  const _CategoryExpensesCard({required this.summary});
  @override
  State<_CategoryExpensesCard> createState() => _CategoryExpensesCardState();
}

class _CategoryExpensesCardState extends State<_CategoryExpensesCard> {
  int? _selectedIndex;
  static const _colors = <Color>[
    Color(0xFF2563EB), Color(0xFF16A34A), Color(0xFFF59E0B),
    Color(0xFF9333EA), Color(0xFFEF4444), Color(0xFF0891B2),
    Color(0xFFEA580C), Color(0xFF64748B), Color(0xFFDB2777),
    Color(0xFF65A30D),
  ];

  @override
  Widget build(BuildContext context) {
    final summary = widget.summary;
    final categories = summary?.expensesByCategory ?? const <CategoryExpenseTotal>[];
    final total = summary?.expenses ?? 0;
    final selected = _selectedIndex != null && _selectedIndex! < categories.length
        ? _selectedIndex! : (categories.isNotEmpty ? 0 : null);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.palette.surface, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03),
          blurRadius: 8, offset: const Offset(0, 3))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Dépenses par catégorie', style: TextStyle(fontSize: 17,
          fontWeight: FontWeight.bold, color: context.palette.text)),
        const SizedBox(height: 5),
        Text('Touchez une part du graphique pour voir le détail.',
          style: TextStyle(fontSize: 13, color: context.palette.secondaryText)),
        const SizedBox(height: 22),
        if (summary == null)
          const SizedBox(height: 190, child: Center(child: CircularProgressIndicator()))
        else if (categories.isEmpty || total <= 0)
          SizedBox(height: 190, child: Center(child: Column(
            mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.pie_chart_outline_rounded, size: 38, color: context.palette.mutedText),
              SizedBox(height: 10),
              Text('Aucune dépense enregistrée pour cette période.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: context.palette.secondaryText)),
            ])))
        else ...[
          SizedBox(height: 210, child: Center(child: SizedBox(
            width: 190, height: 190,
            child: Stack(alignment: Alignment.center, children: [
              GestureDetector(
                onTapDown: (details) {
                  final dx = details.localPosition.dx - 95;
                  final dy = details.localPosition.dy - 95;
                  final distance = math.sqrt(dx * dx + dy * dy);
                  if (distance < 48 || distance > 105) return;
                  var angle = math.atan2(dy, dx) + math.pi / 2;
                  if (angle < 0) angle += 2 * math.pi;
                  var accumulated = 0.0;
                  for (var i = 0; i < categories.length; i++) {
                    accumulated += categories[i].amount / total * 2 * math.pi;
                    if (angle <= accumulated) {
                      setState(() => _selectedIndex = i);
                      break;
                    }
                  }
                },
                child: CustomPaint(size: const Size(190, 190),
                  painter: _CategoryDonutPainter(
                    values: categories.map((item) => item.amount.toDouble()).toList(),
                    colors: _colors)),
              ),
              IgnorePointer(child: Padding(padding: const EdgeInsets.all(42),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(selected == null ? _formatCategoryTotal(total)
                    : '${(categories[selected].amount * 100 / total).round()}%',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold,
                      color: context.palette.text)),
                  const SizedBox(height: 4),
                  Text(selected == null ? 'Total dépensé' : categories[selected].category,
                    maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: context.palette.secondaryText)),
                ]))),
            ])))),
          const SizedBox(height: 18),
          ...List.generate(categories.length, (index) {
            final item = categories[index];
            final color = _colors[index % _colors.length];
            final isSelected = selected == index;
            final percentage = item.amount * 100 / total;
            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _selectedIndex = index),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
                decoration: BoxDecoration(
                  color: isSelected ? color.withValues(alpha: 0.08) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  Container(width: 11, height: 11,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                  const SizedBox(width: 9),
                  Expanded(child: Text(item.category, style: TextStyle(fontSize: 13,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: context.palette.bodyText))),
                  Text('${percentage.toStringAsFixed(1)} %',
                    style: TextStyle(fontSize: 12, color: context.palette.secondaryText)),
                  const SizedBox(width: 12),
                  Text(_formatCategoryTotal(item.amount),
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                      color: context.palette.text)),
                ]),
              ),
            );
          }),
        ],
      ]),
    );
  }
}

class _CategoryDonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  const _CategoryDonutPainter({required this.values, required this.colors});
  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (sum, value) => sum + value);
    if (total <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 22.0;
    final radius = math.min(size.width, size.height) / 2 - strokeWidth / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    var startAngle = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * math.pi;
      final paint = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep;
    }
  }
  @override
  bool shouldRepaint(covariant _CategoryDonutPainter oldDelegate) =>
    oldDelegate.values != values || oldDelegate.colors != colors;
}

class _PeriodComparisonCard extends StatelessWidget {
  final StatisticsService service;
  final DateTime start;
  final DateTime end;
  final bool monthlyBuckets;

  const _PeriodComparisonCard({
    required this.service,
    required this.start,
    required this.end,
    required this.monthlyBuckets,
  });

  String _formatAmount(int amount) {
    final digits = amount.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return '${buffer.toString()} FCFA';
  }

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
                  'Total des revenus : ${_formatAmount(points.fold<int>(0, (sum, point) => sum + point.income))}',
                  style: TextStyle(
                    fontSize: 12,
                    color: context.palette.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Total des dépenses : ${_formatAmount(points.fold<int>(0, (sum, point) => sum + point.expenses))}',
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

class _FinancialInsightCard extends StatelessWidget {
  const _FinancialInsightCard();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: context.palette.infoSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.infoBorder)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.lightbulb_outline_rounded, color: context.palette.accent, size: 22),
          SizedBox(width: 10),
          Text('Bilan financier intelligent', style: TextStyle(fontSize: 15,
            fontWeight: FontWeight.w600, color: context.palette.text)),
        ]),
        const SizedBox(height: 12),
        Text('Vos conseils personnalisés apparaîtront ici '
          'après vos premières opérations.', style: TextStyle(fontSize: 13,
          height: 1.5, color: context.palette.bodyText)),
      ]),
    );
  }
}

class _SavingsEvolutionCard extends StatelessWidget {
  final SavingsService service;
  final DateTime start;
  final DateTime end;
  final bool monthlyBuckets;

  const _SavingsEvolutionCard({
    required this.service,
    required this.start,
    required this.end,
    required this.monthlyBuckets,
  });

  String _formatAmount(int amount) {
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
    return StreamBuilder<List<SavingsEvolutionPoint>>(
      stream: service.watchEvolution(
        start: start,
        end: end,
        monthlyBuckets: monthlyBuckets,
      ),
      builder: (context, snapshot) {
        final points = snapshot.data ?? const <SavingsEvolutionPoint>[];
        final hasMovement = points.any((point) => point.hasMovement);
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: context.palette.border),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10, offset: const Offset(0, 3))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Évolution de votre épargne', style: TextStyle(fontSize: 15,
              fontWeight: FontWeight.w600, color: context.palette.text)),
            const SizedBox(height: 6),
            Text(monthlyBuckets ? 'Progression par mois' : 'Progression par jour',
              style: TextStyle(fontSize: 12, color: context.palette.secondaryText)),
            const SizedBox(height: 18),
            if (snapshot.hasError)
              SizedBox(height: 130, child: Center(child: Text(
                'Impossible de charger l’évolution de l’épargne.',
                style: TextStyle(color: context.palette.alert))))
            else if (!snapshot.hasData)
              const SizedBox(height: 130, child: Center(child: CircularProgressIndicator()))
            else if (points.isEmpty || !hasMovement)
              Container(height: 130, width: double.infinity,
                decoration: BoxDecoration(color: context.palette.background,
                  borderRadius: BorderRadius.circular(12)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.savings_outlined, size: 32, color: context.palette.mutedText),
                  SizedBox(height: 8),
                  Text('Aucun mouvement d’épargne sur cette période.',
                    style: TextStyle(fontSize: 12, color: context.palette.secondaryText)),
                ]))
            else ...[
              SizedBox(height: 150, width: double.infinity,
                child: CustomPaint(painter: _SavingsEvolutionPainter(palette: context.palette, 
                  values: points.map((point) => point.amount.toDouble()).toList()))),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(points.first.label, style: TextStyle(fontSize: 10, color: context.palette.secondaryText)),
                Text(points.last.label, style: TextStyle(fontSize: 10, color: context.palette.secondaryText)),
              ]),
              const SizedBox(height: 10),
              Text('Épargne à la fin de la période : ${_formatAmount(points.last.amount)}',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                  color: context.palette.positive)),
            ],
          ]),
        );
      },
    );
  }
}

class _SavingsEvolutionPainter extends CustomPainter {
  final List<double> values;
  final AppPalette palette;
  const _SavingsEvolutionPainter({required this.values, required this.palette});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const left = 8.0;
    const right = 8.0;
    const top = 12.0;
    const bottom = 12.0;
    final chartWidth = size.width - left - right;
    final chartHeight = size.height - top - bottom;
    final minValue = values.reduce(math.min);
    final maxValue = values.reduce(math.max);
    final range = (maxValue - minValue).abs() < 1 ? 1.0 : maxValue - minValue;
    final gridPaint = Paint()..color = palette.subtleBorder..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      final y = top + chartHeight * i / 3;
      canvas.drawLine(Offset(left, y), Offset(size.width - right, y), gridPaint);
    }
    final path = Path();
    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1 ? size.width / 2 : left + chartWidth * i / (values.length - 1);
      final y = top + chartHeight - ((values[i] - minValue) / range) * chartHeight;
      final point = Offset(x, y);
      points.add(point);
      if (i == 0) { path.moveTo(x, y); } else { path.lineTo(x, y); }
    }
    final linePaint = Paint()..color = palette.positive
      ..style = PaintingStyle.stroke..strokeWidth = 3
      ..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);
    final dotPaint = Paint()..color = palette.positive;
    for (final point in points) {
      canvas.drawCircle(point, 3.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SavingsEvolutionPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.palette != palette;
}
