import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/database/services/savings_service.dart';
import '../../../core/utils/money_format.dart';

class SavingsEvolutionCard extends StatelessWidget {
  final SavingsService service;
  final DateTime start;
  final DateTime end;
  final bool monthlyBuckets;

  const SavingsEvolutionCard({
    super.key,
    required this.service,
    required this.start,
    required this.end,
    required this.monthlyBuckets,
  });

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
              Text('Épargne à la fin de la période : ${formatFcfa(points.last.amount)}',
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
