import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_budget/app/theme/app_theme.dart';
import 'package:smart_budget/features/settings/about_screen.dart';

void main() {
  for (final (name, theme) in [
    ('light', AppTheme.lightTheme),
    ('dark', AppTheme.darkTheme),
  ]) {
    testWidgets('le logo suit le thème ($name)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: theme, home: const AboutScreen()),
      );

      final image = tester.widget<Image>(find.byType(Image));
      final asset = (image.image as AssetImage).assetName;
      expect(asset, 'assets/images/logo_$name.png');
      expect((await rootBundle.load(asset)).lengthInBytes, greaterThan(0));
      expect(find.bySemanticsLabel('Smart Budget'), findsOneWidget);
    });
  }
}
