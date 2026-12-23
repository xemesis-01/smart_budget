
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_budget/app/app.dart';

void main() {
  testWidgets('Smart Budget se construit correctement', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartBudgetApp());

    expect(find.byType(SmartBudgetApp), findsOneWidget);
  });
}



