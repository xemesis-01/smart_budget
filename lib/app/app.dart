import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/preferences/app_preferences.dart';
import '../features/security/app_lock_gate.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class SmartBudgetApp extends StatelessWidget {
  const SmartBudgetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppPreferences>(
      valueListenable: AppPreferencesStore.notifier,
      builder: (context, preferences, _) => MaterialApp.router(
        title: 'Smart Budget',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: preferences.themeMode,
        routerConfig: appRouter,
        // French is the only language: it also applies to the calendars.
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) {
          final dark = Theme.of(context).brightness == Brightness.dark;
          // Keeps the status bar readable on screens without an AppBar.
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: (dark
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark)
                .copyWith(statusBarColor: Colors.transparent),
            child: AppLockGate(child: child ?? const SizedBox.shrink()),
          );
        },
      ),
    );
  }
}
