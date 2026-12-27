import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/services/financial_insight_service.dart';

class FinancialInsightCard extends StatefulWidget {
  final DateTime start;
  final DateTime end;
  final DateTime previousStart;

  const FinancialInsightCard({
    super.key,
    required this.start,
    required this.end,
    required this.previousStart,
  });

  @override
  State<FinancialInsightCard> createState() => _FinancialInsightCardState();
}

class _FinancialInsightCardState extends State<FinancialInsightCard> {
  late Stream<List<FinancialInsight>> _insights = _watch();

  Stream<List<FinancialInsight>> _watch() =>
      FinancialInsightService(appDatabase).watchInsights(
        start: widget.start,
        end: widget.end,
        previousStart: widget.previousStart,
      );

  @override
  void didUpdateWidget(FinancialInsightCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.start != widget.start || oldWidget.end != widget.end) {
      _insights = _watch();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.palette.infoSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.infoBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.lightbulb_outline_rounded,
                color: context.palette.accent,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Bilan financier intelligent',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.palette.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          StreamBuilder<List<FinancialInsight>>(
            stream: _insights,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _text('Impossible de calculer le bilan.');
              }
              if (!snapshot.hasData) return _text('Calcul du bilan…');
              if (snapshot.data!.isEmpty) {
                return _text(
                  'Aucun revenu ni dépense sur cette période. '
                  'Le bilan apparaîtra après vos premières opérations.',
                );
              }
              return Column(
                children: [
                  for (final insight in snapshot.data!)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            insight.isWarning
                                ? Icons.warning_amber_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 18,
                            color: insight.isWarning
                                ? context.palette.alert
                                : context.palette.accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: _text(insight.text)),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _text(String value) => Text(
        value,
        style: TextStyle(
          fontSize: 13,
          height: 1.5,
          color: context.palette.bodyText,
        ),
      );
}
