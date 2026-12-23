
import 'package:material_ui/material_ui.dart';
import '../core/security/app_lock_gate.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class SmartBudgetApp extends StatelessWidget {
  const SmartBudgetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Smart Budget',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: appRouter,
      builder: (context, child) {
      return AppLockGate(
       child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
