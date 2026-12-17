import 'package:flutter/material.dart';

/// Lavender Light colors, named by their role in the interface.
abstract final class CadenceColors {
  static const canvas = Color(0xFFF4EFFB);
  static const surface = Color(0xFFFFFDF9);
  static const textPrimary = Color(0xFF241D32);
  static const textSecondary = Color(0xFF554B64);
  static const selection = Color(0xFFE9DDF8);
  static const onSelection = Color(0xFF493176);
  static const outline = Color(0xFFD9CEE8);
  static const controlOutline = Color(0xFF89779F);
  static const action = Color(0xFF563B86);
  static const onAction = Colors.white;
  static const link = action;
  static const error = Color(0xFF842A40);
  static const errorSurface = Color(0xFFF9E5EA);
  static const errorOnDarkSurface = Color(0xFFFF8A9B);
  static const warning = Color(0xFF704508);
  static const warningSurface = Color(0xFFF9EDD5);
  static const checkInPanel = Color(0xFFEDE5F8);
  static const checkInSurface = Color(0xFFFBF8FF);
  static const checkInAccent = Color(0xFF53317F);
  static const checkInOutline = Color(0xFFA28CBA);
  static const successSurface = Color(0xFFE2F1E7);
  static const onSuccessSurface = Color(0xFF23563F);
}

/// Type roles use logical pixels and the guide's size/line-height pairs.
abstract final class CadenceTextStyles {
  /// The font family registered in pubspec.yaml.
  static const fontFamily = 'DM Sans';
  static const serifFamily = 'Source Serif 4';

  static const pageTitle = TextStyle(
    fontFamily: serifFamily,
    fontSize: 28,
    height: 36 / 28,
    fontWeight: FontWeight.w700,
  );
  static const agendaTitle = TextStyle(
    fontFamily: serifFamily,
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w400,
  );
  static const featuredTitle = TextStyle(
    fontFamily: serifFamily,
    fontSize: 20,
    height: 28 / 20,
    fontStyle: FontStyle.italic,
  );

  static const welcomeHeadline = TextStyle(
    fontFamily: fontFamily,
    fontSize: 40,
    height: 44 / 40,
    fontWeight: FontWeight.w700,
  );
  static const checkInQuestion = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    height: 36 / 32,
    fontWeight: FontWeight.w700,
  );
  static const sleepDuration = TextStyle(
    fontFamily: fontFamily,
    fontSize: 40,
    height: 44 / 40,
    fontWeight: FontWeight.w700,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const greeting = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    height: 30 / 24,
    fontWeight: FontWeight.w600,
  );
  static const sectionHeading = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
  );
  static const taskTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w600,
  );
  static const formInput = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w400,
  );
  static const buttonLabel = taskTitle;
  static const metadata = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
  );
  static const timeLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const fieldLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
  );
  static const tagLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
  );
  static const navigationLabel = tagLabel;
  static const eyebrow = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.56,
  );
}

abstract final class LavendaysBrand {
  static const name = 'Lavendays';
  static const clockAsset = 'assets/brand/lavendays-clock.png';
}

ThemeData lavendaysTheme() {
  const colors = ColorScheme.light(
    primary: CadenceColors.action,
    onPrimary: CadenceColors.onAction,
    primaryContainer: CadenceColors.selection,
    onPrimaryContainer: CadenceColors.textPrimary,
    secondary: CadenceColors.action,
    secondaryContainer: CadenceColors.selection,
    onSecondaryContainer: CadenceColors.textPrimary,
    surface: CadenceColors.surface,
    onSurface: CadenceColors.textPrimary,
    onSurfaceVariant: CadenceColors.textSecondary,
    outline: CadenceColors.controlOutline,
    outlineVariant: CadenceColors.outline,
    error: CadenceColors.error,
    errorContainer: CadenceColors.errorSurface,
  );
  const controlRadius = BorderRadius.all(Radius.circular(CadenceRadii.control));
  final theme = ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    fontFamily: CadenceTextStyles.fontFamily,
    scaffoldBackgroundColor: CadenceColors.canvas,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: CadenceTextStyles.buttonLabel,
        shape: const RoundedRectangleBorder(borderRadius: controlRadius),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: controlRadius),
    ),
  );
  return theme.copyWith(
    textTheme: theme.textTheme.copyWith(
      headlineMedium: CadenceTextStyles.pageTitle.copyWith(
        color: CadenceColors.textPrimary,
      ),
    ),
  );
}

/// Spacing in Flutter logical pixels.
abstract final class CadenceSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

/// Corner radii in Flutter logical pixels.
abstract final class CadenceRadii {
  static const double control = 12;
  static const double card = 16;
  static const double sheet = 24;
}
