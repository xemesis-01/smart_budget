import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_budget/core/database/services/savings_service.dart';
import 'package:smart_budget/core/utils/date_format.dart';
import 'package:smart_budget/features/savings/presentation/savings_goal_dialog.dart';

void main() {
  Future<SavingsGoalInput? Function()> open(
    WidgetTester tester, [
    SavingsGoalBalance? goal,
  ]) async {
    SavingsGoalInput? result;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await showDialog<SavingsGoalInput>(
            context: context,
            builder: (_) => SavingsGoalDialog(goal: goal),
          ),
          child: const Text('Ouvrir'),
        ),
      ),
    ));
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    return () => result;
  }

  testWidgets('crée un objectif avec une échéance', (tester) async {
    final result = await open(tester);
    await tester.tap(find.text('Créer'));
    await tester.pump();
    expect(find.textContaining('supérieur à 0'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, ' Moto ');
    await tester.enterText(find.byType(TextField).last, '15 000');
    await tester.tap(find.text('Ajouter une échéance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Valider'));
    await tester.pumpAndSettle();
    final today = formatDate(DateTime.now());
    expect(find.text('Échéance : $today'), findsOneWidget);
    await tester.tap(find.text('Créer'));
    await tester.pumpAndSettle();

    expect(result()!.name, 'Moto');
    expect(result()!.targetAmount, 15000);
    expect(formatDate(result()!.deadline!), today);
  });

  testWidgets('retire l’échéance puis annule sans erreur', (tester) async {
    final goal = SavingsGoalBalance(
      id: 1,
      name: 'Moto',
      targetAmount: 900,
      savedAmount: 0,
      createdAt: DateTime(2026),
      deadline: DateTime(2026, 2, 3),
    );
    var result = await open(tester, goal);
    await tester.tap(find.byTooltip('Retirer l’échéance'));
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(result()!.deadline, isNull);

    result = await open(tester, goal);
    await tester.enterText(find.byType(TextField).first, 'Autre');
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(result(), isNull);
    expect(tester.takeException(), isNull);
  });
}
