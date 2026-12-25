import 'package:flutter/material.dart';

/// Central colour palette for PocketFlow — dark "D" theme (21/12/2026).
///
/// Inspired by the Figma Community file "Expensify – Budget Tracker App":
/// deep indigo background, indigo cards, gold accent, and purple / teal /
/// orange for charts and progress rings.
///
/// The older names (green700, gray600, limeBg ...) are kept so every screen
/// still compiles; they now point to the dark palette by MEANING:
///  - green700 / green800 / lime = the accent (gold)
///  - green600 / green500 / green400 = "good" fills (teal)
///  - green50 / green100 / limeBg / gray100 = tinted card fills (dark)
///  - green200 / gray200 / gray300 = borders and tracks (dark)
///  - ink / gray700 / gray600 / gray500 = text, light to muted
/// Text on a gold fill uses [onPrimary]; text on hero cards uses [white]
/// and [heroMuted].
class AppColors {
  AppColors._();

  // ---- Surfaces ----
  static const background = Color(0xFF15142A);
  static const surface = Color(0xFF1F1D3D); // cards, sheets, dialogs, inputs
  static const surfaceHigh = Color(0xFF29274C); // chips, tiles inside cards

  // ---- Accent (gold) ----
  static const gold = Color(0xFFF4B740);
  static const goldLight = Color(0xFFFFD27A);
  static const onPrimary = Color(0xFF15142A); // text/icons on gold

  // ---- Chart / ring colours ----
  static const purple = Color(0xFF8B6CF6);
  static const teal = Color(0xFF1CC6D6);
  static const tealDark = Color(0xFF0E9AA8); // logo wave shade
  static const orange = Color(0xFFF2703F);

  // ---- Brand names kept for compatibility ----
  static const darkGreen = Color(0xFF0E0D20);
  static const green = gold;
  static const lime = gold;
  static const muted = Color(0xFFB9B5CF);

  // ---- "Green" scale, now accent + teal + dark tints ----
  static const green900 = darkGreen; // snackbar / deepest surface
  static const green800 = goldLight; // emphasis text
  static const green700 = gold; // primary accent
  static const green600 = teal; // positive bars and fills
  static const green500 = Color(0xFF4FD8E4);
  static const green400 = Color(0xFF7FE3EC);
  static const green200 = Color(0xFF3A3860); // borders
  static const green100 = Color(0xFF3A3326); // gold-tinted fill
  static const green50 = Color(0xFF26244A); // subtle fill

  static const limeBg = Color(0xFF332D27); // warm tinted fill

  // ---- Neutrals ----
  static const white = Color(0xFFFFFFFF); // text/icons on dark or coloured fills
  static const ink = Color(0xFFF3F1FA); // main text

  static const gray700 = Color(0xFFD6D2E8);
  static const gray600 = muted;
  static const gray500 = Color(0xFF928EAE);
  static const gray300 = Color(0xFF3A3860);
  static const gray200 = Color(0xFF2C2A4E);
  static const gray100 = Color(0xFF252347);

  // ---- Text on hero (dark gradient) cards ----
  static const heroMuted = Color(0xFFC9C4E2);

  // ---- Status ----
  static const amber = orange;
  static const amberBg = Color(0xFF3B2632);
  static const red = Color(0xFFFF6B6B);
  static const redBg = Color(0xFF3D1F2C);

  // ---- Translucent white overlays (used on hero cards) ----
  static const white14 = Color(0x24FFFFFF);
  static const white18 = Color(0x2EFFFFFF);
  static const white20 = Color(0x33FFFFFF);

  static const List<Color> primaryGradient = [Color(0xFF2E2C58), surface];
  static const List<Color> logoGradient = [gold, orange];
}
