import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/database/services/statistics_service.dart';
import '../../../core/utils/money_format.dart';

class CategoryExpensesCard extends StatefulWidget {
  final StatisticsSummary? summary;
  const CategoryExpensesCard({super.key, required this.summary});
  @override
  State<CategoryExpensesCard> createState() => _CategoryExpensesCardState();
}

class _CategoryExpensesCardState extends State<CategoryExpensesCard> {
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
                  Text(selected == null ? formatFcfa(total)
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
                  Text(formatFcfa(item.amount),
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
