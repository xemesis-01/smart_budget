import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_budget/core/utils/date_format.dart';
import 'package:smart_budget/features/statistics/presentation/statistics_screen.dart';

import '../../support/flow_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;

  setUpAll(() => directory = useTemporaryDatabase());
  // The database is left open: queries started under the simulated clock of
  // the test never let it close.
  tearDownAll(() => directory.deleteSync(recursive: true));

  testWidgets('la période personnalisée se choisit et s’affiche en français',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('fr'),
      supportedLocales: [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(body: StatisticsScreen()),
    ));
    await waitFor(tester, find.text('Personnalisée'));

    // Annuler garde la période du mois.
    await tapOn(tester, find.text('Personnalisée'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Choisir une période'), findsOneWidget);
    expect(find.text('L'), findsWidgets, reason: 'lundi en premier');
    await tapOn(tester, find.byType(CloseButton));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Du '), findsNothing);

    // Un seul jour : le premier du mois.
    await tapOn(tester, find.text('Personnalisée'));
    await tester.pump(const Duration(seconds: 1));
    await tapOn(tester, find.text('1').last);
    await tapOn(tester, find.text('1').last);
    await tapOn(tester, find.text('Valider'));
    await tester.pump(const Duration(seconds: 1));
    final now = DateTime.now();
    final first = formatDate(DateTime(now.year, now.month));
    expect(find.text('Du $first au $first'), findsOneWidget);
    // Pending queries must end before the database can be closed.
    await settleDatabase(tester);
    await tester.pumpWidget(const SizedBox());
    await settleDatabase(tester);
  });
}
