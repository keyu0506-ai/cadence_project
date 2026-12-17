import 'package:flutter/material.dart';

/// Lavendays v1 tokens. Hyphenated names use Dart lowerCamelCase.
abstract final class Lavendays {
  static const canvas = Color(0xFFF4EFFB);
  static const surface = Color(0xFFFFFDF9);
  static const selection = Color(0xFFE9DDF8);
  static const ink = Color(0xFF241D32);
  static const secondary = Color(0xFF554B64);
  static const action = Color(0xFF563B66);
  static const onAction = surface;
  static const border = Color(0xFFD9CEEB);
  static const outline = Color(0xFF8C78AE);
  static const accent = Color(0xFF9B84C9);
  static const clockTile = Color(0xFF8268A2);
  static const double clockTileSize = 88;
  static const double authClockTileSize = 56;
  static const double authHeaderHeight = 180;
  static const authSheetEntrance = Duration(milliseconds: 420);
  static const successSurface = Color(0xFFE4F1E4);
  static const successInk = Color(0xFF2E6B3C);
  static const warningSurface = Color(0xFFFBEFD3);
  static const warningInk = Color(0xFF7A5212);
  static const errorSurface = Color(0xFFFBE4EC);
  static const errorInk = Color(0xFFA12558);
  static const double space1 = 4;
  static const double space2 = 8;
  static const double space3 = 12;
  static const double space4 = 16;
  static const double space5 = 20;
  static const double space6 = 24;
  static const double space8 = 32;
  static const double radiusSm = 6;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 24;
  static const double radiusPill = 999;
  static const shadowCard = [
    BoxShadow(color: Color(0x0A241D32), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(color: Color(0x12563B66), offset: Offset(0, 6), blurRadius: 18),
  ];
  static const serif = 'Fraunces';
  static const sans = 'Instrument Sans';
  static const display = TextStyle(
    fontFamily: serif,
    fontSize: 40,
    height: 44 / 40,
    fontWeight: FontWeight.w700,
    color: ink,
    fontVariations: [FontVariation('wght', 700)],
  );
  static const headline = TextStyle(
    fontFamily: serif,
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w700,
    color: ink,
    fontVariations: [FontVariation('wght', 700)],
  );
  static const taskDetailTitle = TextStyle(
    fontFamily: serif,
    fontSize: 32,
    height: 35 / 32,
    fontWeight: FontWeight.w500,
    color: ink,
    fontVariations: [FontVariation('wght', 500)],
  );
  static const section = TextStyle(
    fontFamily: serif,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w700,
    color: ink,
    fontVariations: [FontVariation('wght', 700)],
  );
  static const feature = TextStyle(
    fontFamily: serif,
    fontSize: 24,
    height: 30 / 24,
    fontWeight: FontWeight.w400,
    color: ink,
    fontVariations: [FontVariation('wght', 400)],
  );
  static const item = TextStyle(
    fontFamily: serif,
    fontSize: 20,
    height: 26 / 20,
    fontWeight: FontWeight.w400,
    color: ink,
    fontVariations: [FontVariation('wght', 400)],
  );
  static const dateDay = TextStyle(
    fontFamily: serif,
    fontSize: 17,
    height: 22 / 17,
    fontWeight: FontWeight.w400,
    color: ink,
    fontVariations: [FontVariation('wght', 400)],
  );
  static const dateNum = TextStyle(
    fontFamily: serif,
    fontSize: 22,
    height: 26 / 22,
    fontWeight: FontWeight.w600,
    color: ink,
    fontVariations: [FontVariation('wght', 600)],
  );
  static const prompt = TextStyle(
    fontFamily: sans,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w500,
    color: ink,
  );
  static const bodyStrong = TextStyle(
    fontFamily: sans,
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
    color: ink,
  );
  static const body = TextStyle(
    fontFamily: sans,
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w400,
    color: ink,
  );
  static const time = TextStyle(
    fontFamily: sans,
    fontSize: 17,
    height: 22 / 17,
    fontWeight: FontWeight.w500,
    color: ink,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const button = TextStyle(
    fontFamily: sans,
    fontSize: 17,
    height: 22 / 17,
    fontWeight: FontWeight.w600,
    color: ink,
  );
  static const label = TextStyle(
    fontFamily: sans,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w500,
    color: ink,
  );
  static const caption = TextStyle(
    fontFamily: sans,
    fontSize: 13,
    height: 16 / 13,
    fontWeight: FontWeight.w500,
    color: ink,
  );
  static const timelineTitle = TextStyle(
    fontFamily: serif,
    fontSize: 17,
    height: 22 / 17,
    color: ink,
  );
  static const checkInQuestion = TextStyle(
    fontFamily: serif,
    fontSize: 28,
    height: 1.2,
    color: ink,
  );
  static const checkInEmoji = TextStyle(fontSize: 40, height: 1.2);
  static const moodEmoji = TextStyle(fontSize: 28, height: 1.2);
  static const choiceEmoji = TextStyle(fontSize: 21, height: 1.2);
  static const checkInTime = TextStyle(
    fontFamily: serif,
    fontSize: 55,
    height: 1.12,
    fontWeight: FontWeight.w400,
    color: ink,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

ThemeData buildLavendaysTheme() {
  const scheme = ColorScheme.light(
    primary: Lavendays.action,
    onPrimary: Lavendays.onAction,
    primaryContainer: Lavendays.selection,
    onPrimaryContainer: Lavendays.ink,
    secondary: Lavendays.secondary,
    onSecondary: Lavendays.onAction,
    secondaryContainer: Lavendays.selection,
    onSecondaryContainer: Lavendays.ink,
    surface: Lavendays.surface,
    onSurface: Lavendays.ink,
    onSurfaceVariant: Lavendays.secondary,
    surfaceTint: Colors.transparent,
    outline: Lavendays.outline,
    outlineVariant: Lavendays.border,
    error: Lavendays.errorInk,
    errorContainer: Lavendays.errorSurface,
    onErrorContainer: Lavendays.errorInk,
    onError: Lavendays.surface,
  );
  const control = BorderRadius.all(Radius.circular(Lavendays.radiusMd));
  const card = BorderRadius.all(Radius.circular(Lavendays.radiusLg));
  const field = OutlineInputBorder(
    borderRadius: control,
    borderSide: BorderSide(color: Lavendays.outline, width: 1.5),
  );
  const fieldError = OutlineInputBorder(
    borderRadius: control,
    borderSide: BorderSide(color: Lavendays.errorInk, width: 2),
  );
  const controlShape = RoundedRectangleBorder(borderRadius: control);
  final actionStyle = ButtonStyle(
    textStyle: const WidgetStatePropertyAll(Lavendays.button),
    minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(
        horizontal: Lavendays.space5,
        vertical: Lavendays.space3,
      ),
    ),
    shape: const WidgetStatePropertyAll(controlShape),
    side: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.focused)
          ? const BorderSide(color: Lavendays.outline, width: 2)
          : null,
    ),
  );
  ThemeData theme = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: Lavendays.canvas,
    fontFamily: Lavendays.sans,
    dividerTheme: const DividerThemeData(
      color: Lavendays.border,
      space: 1,
      thickness: 1,
    ),
    cardTheme: const CardThemeData(
      color: Lavendays.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: card),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Lavendays.surface,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      labelStyle: Lavendays.label.copyWith(color: Lavendays.secondary),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith(
        (states) => Lavendays.label.copyWith(
          color: states.contains(WidgetState.error)
              ? Lavendays.errorInk
              : Lavendays.action,
        ),
      ),
      errorStyle: Lavendays.label.copyWith(color: Lavendays.errorInk),
      border: field,
      enabledBorder: field,
      focusedBorder: const OutlineInputBorder(
        borderRadius: control,
        borderSide: BorderSide(color: Lavendays.action, width: 2),
      ),
      errorBorder: fieldError,
      focusedErrorBorder: fieldError,
      constraints: const BoxConstraints(minHeight: 52),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Lavendays.space4,
        vertical: Lavendays.space3,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Lavendays.action,
        foregroundColor: Lavendays.onAction,
        disabledBackgroundColor: Lavendays.selection,
        disabledForegroundColor: Lavendays.secondary,
      ).merge(actionStyle),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
                backgroundColor: Lavendays.surface,
                foregroundColor: Lavendays.action,
                disabledBackgroundColor: Lavendays.selection,
                disabledForegroundColor: Lavendays.secondary,
              )
              .merge(actionStyle)
              .copyWith(
                side: WidgetStateProperty.resolveWith(
                  (states) => BorderSide(
                    color: states.contains(WidgetState.disabled)
                        ? Colors.transparent
                        : Lavendays.outline,
                    width: states.contains(WidgetState.focused) ? 2 : 1.5,
                  ),
                ),
              ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Lavendays.action,
        disabledForegroundColor: Lavendays.secondary,
        disabledBackgroundColor: Lavendays.selection,
      ).merge(actionStyle),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Lavendays.surface,
      elevation: 0,
      indicatorColor: Lavendays.selection,
      indicatorShape: const RoundedRectangleBorder(borderRadius: card),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => Lavendays.caption.copyWith(
          color: states.contains(WidgetState.selected)
              ? Lavendays.action
              : Lavendays.ink,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? Lavendays.action
              : Lavendays.ink,
          size: 24,
        ),
      ),
    ),
  );
  return theme.copyWith(
    textTheme: const TextTheme(
      displayLarge: Lavendays.display,
      headlineMedium: Lavendays.headline,
      titleLarge: Lavendays.section,
      headlineSmall: Lavendays.feature,
      titleMedium: Lavendays.item,
      titleSmall: Lavendays.bodyStrong,
      bodyLarge: Lavendays.body,
      bodyMedium: Lavendays.body,
      bodySmall: Lavendays.caption,
      labelLarge: Lavendays.button,
      labelMedium: Lavendays.label,
      labelSmall: Lavendays.caption,
    ),
  );
}
