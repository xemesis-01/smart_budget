import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/services/debt_loan_service.dart';
import '../../../core/utils/money_format.dart';

class DebtSummaryCard extends StatefulWidget {
  const DebtSummaryCard({super.key});

  @override
  State<DebtSummaryCard> createState() => _DebtSummaryCardState();
}

class _DebtSummaryCardState extends State<DebtSummaryCard> {
  final _totals = DebtLoanService(appDatabase).watchTotals();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DebtLoanTotals>(
      stream: _totals,
      builder: (context, snapshot) => _buildCard(
        context,
        snapshot.hasError
            ? (_) => 'Indisponible'
            : snapshot.hasData
                ? (amount) => formatFcfa(amount(snapshot.data!))
                : (_) => '...',
      ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    String Function(int Function(DebtLoanTotals) amount) label,
  ) {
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
                amount: label((totals) => totals.toRepay),
                color: context.palette.alert,
                icon: Icons.arrow_upward_rounded,
              ),
              const SizedBox(height: 16),
              Divider(color: context.palette.subtleBorder),
              const SizedBox(height: 16),
              _DebtInfo(
                label: 'À recevoir',
                amount: label((totals) => totals.toReceive),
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
