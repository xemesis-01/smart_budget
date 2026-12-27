import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/database/services/monthly_budget_service.dart';
import '../../../core/utils/money_format.dart';

class DailyRecommendationCard extends StatelessWidget {
  const DailyRecommendationCard({super.key});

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
          amountLabel = 'Dépassement : ${formatFcfa(summary.exceeded)}';
          accentColor = context.palette.alert;
          icon = Icons.warning_amber_rounded;
        } else if (summary.remaining == 0) {
          message = 'Vous avez utilisé tout votre budget mensuel. Évitez les dépenses supplémentaires.';
          amountLabel = 'Budget restant : 0 FCFA';
          accentColor = context.palette.alert;
          icon = Icons.info_outline_rounded;
        } else {
          message = 'Pour respecter votre budget, essayez de ne pas dépasser ce montant aujourd’hui. Le conseil sera recalculé après chaque dépense.';
          amountLabel = 'À dépenser au maximum aujourd’hui : ${formatFcfa(dailyLimit)}';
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
