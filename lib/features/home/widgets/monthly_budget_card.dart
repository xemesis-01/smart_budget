import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/database/services/monthly_budget_service.dart';
import '../../../core/utils/money_format.dart';

// Carte du budget mensuel
class MonthlyBudgetCard extends StatelessWidget {
  const MonthlyBudgetCard({super.key});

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
                Text(summary.budget == 0 ? 'À définir' : formatFcfa(summary.budget), style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: context.palette.text)),
                const SizedBox(height: 20),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(value: summary.progress, minHeight: 9, backgroundColor: context.palette.subtleBorder, valueColor: AlwaysStoppedAnimation<Color>(context.palette.accent)),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(child: _BudgetInfo(label: 'Dépensé', amount: formatFcfa(summary.spent), color: context.palette.alert)),
                    Expanded(child: _BudgetInfo(label: 'Restant', amount: formatFcfa(remaining), color: remaining < 0 ? context.palette.alert : context.palette.positive)),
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
                          'Vous avez dépassé votre budget mensuel de ${formatFcfa(exceeded)}',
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
