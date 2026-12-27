import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_budget/core/database/app_database.dart';
import 'package:smart_budget/core/database/services/wallet_service.dart';
import 'package:smart_budget/features/wallets/add_wallet_screen.dart';
import 'package:smart_budget/features/wallets/edit_wallet_screen.dart';

import '../../support/flow_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;

  setUpAll(() => directory = useTemporaryDatabase());
  tearDownAll(() async {
    await appDatabase.close();
    directory.deleteSync(recursive: true);
  });

  Future<void> openForm(WidgetTester tester, Widget form) async {
    tester.view.physicalSize = const Size(1200, 4200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => form),
            ),
            child: const Text('Ouvrir'),
          ),
        ),
      ),
    ));
    await tapOn(tester, find.text('Ouvrir'));
    await waitFor(tester, find.byType(TextFormField));
  }

  Future<List<Wallet>> wallets(WidgetTester tester) async =>
      (await tester.runAsync(
        () => appDatabase.select(appDatabase.wallets).get(),
      ))!;

  testWidgets('un nom et un type trop longs sont limités à la saisie',
      (tester) async {
    await openForm(tester, const AddWalletScreen());
    await tapOn(tester, find.byType(DropdownButtonFormField<String>));
    await tapOn(tester, find.text('Autre').last);
    await tester.enterText(find.byType(TextFormField).at(0), 'n' * 100);
    await tester.enterText(find.byType(TextFormField).at(1), 't' * 40);
    await tester.enterText(find.byType(TextFormField).at(2), '0');
    await tapOn(tester, find.byType(ElevatedButton));
    await waitFor(tester, find.text('Portefeuille créé avec succès !'));

    final wallet = (await wallets(tester)).single;
    expect(wallet.name, 'n' * 80);
    expect(wallet.type, 't' * 30);

    await openForm(
      tester,
      EditWalletScreen(
        wallet: WalletBalance(
          id: wallet.id,
          name: wallet.name,
          type: wallet.type,
          balance: 0,
          createdAt: wallet.createdAt,
        ),
      ),
    );
    // A full field ignores new text until it is cleared.
    await tester.enterText(find.byType(TextFormField).at(0), '');
    await tester.enterText(find.byType(TextFormField).at(1), '');
    await tester.enterText(find.byType(TextFormField).at(0), 'm' * 100);
    await tester.enterText(find.byType(TextFormField).at(1), 'u' * 40);
    await tapOn(tester, find.byType(ElevatedButton));
    await waitFor(tester, find.text('Portefeuille modifié avec succès.'));

    final edited = (await wallets(tester)).single;
    expect(edited.name, 'm' * 80);
    expect(edited.type, 'u' * 30);
    await closeScreen(tester);
  });

  testWidgets('un texte trop long en émojis est refusé avec la raison',
      (tester) async {
    final before = (await wallets(tester)).length;
    await openForm(tester, const AddWalletScreen());
    await tapOn(tester, find.byType(DropdownButtonFormField<String>));
    await tapOn(tester, find.text('Autre').last);
    // An emoji is one character on screen, but two in the database.
    await tester.enterText(find.byType(TextFormField).at(0), '💰' * 50);
    await tester.enterText(find.byType(TextFormField).at(1), '💰' * 20);
    await tester.enterText(find.byType(TextFormField).at(2), '0');
    await tapOn(tester, find.byType(ElevatedButton));

    expect(find.text('Ce nom est trop long.'), findsOneWidget);
    expect(find.text('Ce type est trop long.'), findsOneWidget);
    expect(await wallets(tester), hasLength(before));
    await closeScreen(tester);
  });
}
