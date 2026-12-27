import 'package:material_ui/material_ui.dart';

/// Colours that change between the light and dark themes.
/// Fixed brand colours (buttons, coloured cards) stay in `AppColors`.
class AppPalette {
  final Color background;
  final Color surface;
  final Color neutralSurface;
  final Color border;
  final Color subtleBorder;
  final Color track;

  final Color text;
  final Color bodyText;
  final Color secondaryText;
  final Color mutedText;

  /// Blue, green and red used for text and icons.
  final Color accent;
  final Color positive;
  final Color alert;

  final Color infoSurface;
  final Color infoBorder;
  final Color infoText;
  final Color positiveSurface;
  final Color positiveText;
  final Color alertSurface;
  final Color alertText;
  final Color warningSurface;
  final Color warningText;

  const AppPalette._({
    required this.background,
    required this.surface,
    required this.neutralSurface,
    required this.border,
    required this.subtleBorder,
    required this.track,
    required this.text,
    required this.bodyText,
    required this.secondaryText,
    required this.mutedText,
    required this.accent,
    required this.positive,
    required this.alert,
    required this.infoSurface,
    required this.infoBorder,
    required this.infoText,
    required this.positiveSurface,
    required this.positiveText,
    required this.alertSurface,
    required this.alertText,
    required this.warningSurface,
    required this.warningText,
  });

  static const light = AppPalette._(
    background: Color(0xFFF8FAFC),
    surface: Color(0xFFFFFFFF),
    neutralSurface: Color(0xFFF1F5F9),
    border: Color(0xFFD8E1ED),
    subtleBorder: Color(0xFFE2E8F0),
    track: Color(0xFFCBD5E1),
    text: Color(0xFF172033),
    bodyText: Color(0xFF475569),
    secondaryText: Color(0xFF64748B),
    mutedText: Color(0xFF94A3B8),
    accent: Color(0xFF2563EB),
    positive: Color(0xFF16A34A),
    alert: Color(0xFFDC2626),
    infoSurface: Color(0xFFEFF6FF),
    infoBorder: Color(0xFFBFDBFE),
    infoText: Color(0xFF1E3A8A),
    positiveSurface: Color(0xFFDCFCE7),
    positiveText: Color(0xFF166534),
    alertSurface: Color(0xFFFEE2E2),
    alertText: Color(0xFF991B1B),
    warningSurface: Color(0xFFFFEDD5),
    warningText: Color(0xFF9A3412),
  );

  static const dark = AppPalette._(
    background: Color(0xFF0F172A),
    surface: Color(0xFF1E293B),
    neutralSurface: Color(0xFF334155),
    border: Color(0xFF334155),
    subtleBorder: Color(0xFF334155),
    track: Color(0xFF475569),
    text: Color(0xFFF1F5F9),
    bodyText: Color(0xFFCBD5E1),
    secondaryText: Color(0xFFA3B1C6),
    mutedText: Color(0xFF8493A8),
    accent: Color(0xFF60A5FA),
    positive: Color(0xFF4ADE80),
    alert: Color(0xFFF87171),
    infoSurface: Color(0xFF172554),
    infoBorder: Color(0xFF1E40AF),
    infoText: Color(0xFFBFDBFE),
    positiveSurface: Color(0xFF14532D),
    positiveText: Color(0xFFBBF7D0),
    alertSurface: Color(0xFF5B1A1A),
    alertText: Color(0xFFFECACA),
    warningSurface: Color(0xFF5A2A10),
    warningText: Color(0xFFFED7AA),
  );
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).brightness == Brightness.dark
      ? AppPalette.dark
      : AppPalette.light;
}
