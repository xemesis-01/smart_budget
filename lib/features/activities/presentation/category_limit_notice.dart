import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/category_limit_service.dart';
import '../../../core/utils/money_format.dart';
import '../../../app/theme/app_palette.dart';

/// Shows what is left of a category limit while an expense is being entered.
/// It warns about an overrun but never prevents saving.
class CategoryLimitNotice extends StatefulWidget {
  final String category;
  final DateTime month;
  final TextEditingController amountController;

  const CategoryLimitNotice({
    super.key,
    required this.category,
    required this.month,
    required this.amountController,
  });

  @override
  State<CategoryLimitNotice> createState() => _CategoryLimitNoticeState();
}

class _CategoryLimitNoticeState extends State<CategoryLimitNotice> {
  final _service = CategoryLimitService(appDatabase);
  late Stream<CategoryLimitStatus?> _status = _watch();

  Stream<CategoryLimitStatus?> _watch() =>
      _service.watchStatus(widget.category, widget.month);

  @override
  void didUpdateWidget(CategoryLimitNotice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.category != widget.category ||
        oldWidget.month != widget.month) {
      _status = _watch();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CategoryLimitStatus?>(
      stream: _status,
      builder: (context, snapshot) {
        final status = snapshot.data;
        // The previous category stays in the snapshot until the new one loads.
        if (status?.limit == null || status!.name != widget.category) {
          return const SizedBox.shrink();
        }
        return ValueListenableBuilder<TextEditingValue>(
          valueListenable: widget.amountController,
          builder: (context, value, _) {
            final amount = int.tryParse(
                  value.text.replaceAll(RegExp(r'[^0-9]'), ''),
                ) ??
                0;
            final exceeded = status.exceededWith(amount);
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    exceeded > 0
                        ? Icons.warning_amber_rounded
                        : Icons.speed_rounded,
                    size: 18,
                    color: exceeded > 0
                        ? context.palette.alert
                        : context.palette.secondaryText,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      exceeded > 0
                          ? 'Plafond du mois dépassé de ${formatFcfa(exceeded)} avec cette dépense.'
                          : 'Reste ${formatFcfa(status.remaining)} sur un plafond de ${formatFcfa(status.limit!)} ce mois.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        fontWeight:
                            exceeded > 0 ? FontWeight.w600 : FontWeight.w400,
                        color: exceeded > 0
                            ? context.palette.alert
                            : context.palette.secondaryText,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
