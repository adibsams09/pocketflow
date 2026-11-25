import 'package:flutter/material.dart';

import 'app_colors.dart';

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.green700,
      primary: AppColors.green700,
      secondary: AppColors.lime,
      surface: AppColors.white,
      error: AppColors.red,
    ),
    fontFamily: 'Roboto',
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.green700,
      selectionHandleColor: AppColors.green700,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
