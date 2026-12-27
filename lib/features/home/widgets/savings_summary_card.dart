import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/services/savings_service.dart';
import '../../../core/utils/money_format.dart';

class SavingsSummaryCard extends StatelessWidget {
  const SavingsSummaryCard({super.key});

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
                snapshot.hasError ? 'Indisponible' : formatFcfa(totalSaved),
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
