import 'package:flutter/material.dart';

/// Central colour palette for MyBudget.
///
/// Brand colours (from the FYP requirements):
///   Dark Green #073F30, Green #126C51, Lime #B8F02B,
///   Background #F5F8F3, Muted #657F75.
///
/// The older names (green900, green700, gray600 ...) are kept so existing
/// screens continue to compile; they now point to the brand palette.
class AppColors {
  AppColors._();

  // ---- Brand ----
  static const darkGreen = Color(0xFF073F30);
  static const green = Color(0xFF126C51);
  static const lime = Color(0xFFB8F02B);
  static const background = Color(0xFFF5F8F3);
  static const muted = Color(0xFF657F75);

  // ---- Green scale (derived from brand) ----
  static const green900 = darkGreen;
  static const green800 = Color(0xFF0B5541);
  static const green700 = green;
  static const green600 = Color(0xFF1A8A63);
  static const green500 = Color(0xFF2FA678);
  static const green400 = Color(0xFF6CC79C);
  static const green200 = Color(0xFFBFE3D2);
  static const green100 = Color(0xFFDDF0E6);
  static const green50 = Color(0xFFEEF6F1);

  static const limeBg = Color(0xFFF1FBD9);

  // ---- Neutrals ----
  static const white = Color(0xFFFFFFFF);
  static const ink = Color(0xFF13241D);

  static const gray700 = Color(0xFF4B5E56);
  static const gray600 = muted;
  static const gray500 = Color(0xFF8A9C94);
  static const gray300 = Color(0xFFD5DFD9);
  static const gray200 = Color(0xFFE5ECE7);
  static const gray100 = Color(0xFFEFF3EF);

  // ---- Status ----
  static const amber = Color(0xFFDE9C3B);
  static const amberBg = Color(0xFFFBF0DC);
  static const red = Color(0xFFD14F4C);
  static const redBg = Color(0xFFFBE8E7);

  // ---- Translucent white overlays (used on dark green cards) ----
  // Written as ARGB constants so they work on every Flutter version
  // (avoids the deprecated Color.withOpacity()).
  static const white14 = Color(0x24FFFFFF);
  static const white18 = Color(0x2EFFFFFF);
  static const white20 = Color(0x33FFFFFF);

  static const List<Color> primaryGradient = [green700, green900];
  static const List<Color> logoGradient = [green500, green900];
}
