import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Fonts bundled in assets/fonts (see pubspec.yaml):
///  - DM Sans: all body text
///  - Syne: screen titles and names only ([AppFonts.display]); money uses DM Sans
class AppFonts {
  AppFonts._();
  static const body = 'DMSans';
  static const display = 'Syne';
}

/// The six text sizes of the refined design (Phase C1, 25/12/2026).
class AppText {
  AppText._();
  static const double figure = 34; // the one big amount on a screen
  static const double title = 22;
  static const double section = 18;
  static const double body = 15;
  static const double small = 13;
  static const double tiny = 12;

  /// Digits of equal width, so amounts line up and do not jump.
  static const tabular = [FontFeature.tabularFigures()];
}

/// Rounded corners of buttons.
const appButtonShape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(18)));

ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.gold,
    onPrimary: AppColors.onPrimary,
    secondary: AppColors.teal,
    onSecondary: AppColors.onPrimary,
    tertiary: AppColors.purple,
    onTertiary: AppColors.white,
    error: AppColors.red,
    onError: AppColors.onPrimary,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.gray600,
    surfaceContainerHighest: AppColors.surfaceHigh,
    outline: AppColors.gray300,
    outlineVariant: AppColors.gray200,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    canvasColor: AppColors.background,
    fontFamily: AppFonts.body,
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    dialogTheme: const DialogThemeData(backgroundColor: AppColors.surface, surfaceTintColor: Colors.transparent),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: AppColors.surface,
    ),
    popupMenuTheme: const PopupMenuThemeData(color: AppColors.surfaceHigh, surfaceTintColor: Colors.transparent),
    dividerTheme: const DividerThemeData(color: AppColors.gray200),
    // Chips: solid gold with dark text when picked, outlined otherwise.
    chipTheme: ChipThemeData(
      backgroundColor: Colors.transparent,
      selectedColor: AppColors.gold,
      checkmarkColor: AppColors.onPrimary,
      side: WidgetStateBorderSide.resolveWith((s) => BorderSide(
          color: s.contains(WidgetState.selected) ? AppColors.gold : AppColors.fieldBorder)),
      labelStyle: TextStyle(
        fontFamily: AppFonts.body,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: WidgetStateColor.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.onPrimary : AppColors.ink),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.gold,
      foregroundColor: AppColors.onPrimary,
      shape: appButtonShape,
      extendedTextStyle: TextStyle(fontFamily: AppFonts.body, fontSize: AppText.body, fontWeight: FontWeight.w700),
    ),
    // Design A (25/12/2026): Material 3 navigation bar and segmented
    // buttons in the original dark + gold colours.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.navBar,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.green100,
      elevation: 0,
      height: 72,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? AppColors.gold : AppColors.gray600, size: 24)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontSize: AppText.tiny,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? AppColors.gold : AppColors.gray600,
          )),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.green100 : Colors.transparent),
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.gold : AppColors.gray600),
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.gray300)),
        textStyle: const WidgetStatePropertyAll(
            TextStyle(fontFamily: AppFonts.body, fontSize: 13.5, fontWeight: FontWeight.w700)),
      ),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.gold,
      selectionHandleColor: AppColors.gold,
      selectionColor: Color(0x66F4B740),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.gold),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.onPrimary : AppColors.ink),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.gold : AppColors.switchOff),
    ),
  );
}
