
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_budget/app/app.dart';

void main() {
  testWidgets('Smart Budget démarre correctement', (WidgetTester tester) async {
    await tester.pumpWidget(const SmartBudgetApp());

    expect(find.text('Smart Budget'), findsOneWidget);
  });
}
