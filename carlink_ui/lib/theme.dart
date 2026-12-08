import 'package:flutter/material.dart';

/// Colours for a dark car screen. Flat fills and thin borders only: no blur and no large
/// gradients, which a PowerVR GE8300 draws slowly.
abstract final class CarColors {
  static const background = Color(0xFF05070B);
  static const card = Color(0xFF0E131B);
  static const button = Color(0xFF161D28);
  static const border = Color(0xFF1F2A3A);
  static const divider = Color(0xFF2A3546);
  static const accent = Color(0xFF2F7BFF);
  static const accentSoft = Color(0xFF0F2347);
  static const ok = Color(0xFF2ECC71);
  static const warn = Color(0xFFFFB020);
  static const textPrimary = Color(0xFFF2F5FA);
  static const textSecondary = Color(0xFF9AA6B8);
}

ThemeData carTheme() => ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: CarColors.background,
      colorScheme: const ColorScheme.dark(primary: CarColors.accent, surface: CarColors.card),
      textTheme: const TextTheme().apply(bodyColor: CarColors.textPrimary, displayColor: CarColors.textPrimary),
      iconTheme: const IconThemeData(color: CarColors.textPrimary),
      splashFactory: NoSplash.splashFactory,
    );

/// A card: flat fill, thin border; a connected session gets a thin blue edge instead of a glow.
BoxDecoration cardDecoration({bool glow = false}) => BoxDecoration(
      color: CarColors.card,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: glow ? CarColors.accent : CarColors.border, width: glow ? 2 : 1),
    );
