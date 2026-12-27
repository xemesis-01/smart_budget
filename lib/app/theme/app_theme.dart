
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_palette.dart';

class AppTheme {
  AppTheme._();

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.background,
    primaryColor: AppColors.primary,
    fontFamily: 'Inter',
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      secondary: AppColors.darkBlue,
      surface: AppColors.white,
      error: AppColors.alert,
    ),
    dividerTheme: DividerThemeData(color: AppPalette.light.border),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.text,
      elevation: 0,
      centerTitle: false,
    ),
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppPalette.dark.background,
    primaryColor: AppColors.primary,
    fontFamily: 'Inter',
    colorScheme: ColorScheme.dark(
      // Lighter blue: the main one is hard to read on a dark surface.
      primary: AppPalette.dark.accent,
      onPrimary: AppPalette.dark.background,
      secondary: AppColors.darkBlue,
      onSecondary: AppColors.white,
      surface: AppPalette.dark.surface,
      onSurface: AppPalette.dark.text,
      error: AppPalette.dark.alert,
      outline: AppPalette.dark.mutedText,
      outlineVariant: AppPalette.dark.border,
    ),
    dividerTheme: DividerThemeData(color: AppPalette.dark.border),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? AppColors.white : null,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppPalette.dark.background,
      foregroundColor: AppPalette.dark.text,
      elevation: 0,
      centerTitle: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
      ),
    ),
  );
}
