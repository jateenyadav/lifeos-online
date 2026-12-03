import 'package:flutter/material.dart';
import '../spendsense/core/theme.dart';

/// SpendSense screens inside LifeOS use LifeOS's "neon glass" colours.
const lifeOsMoneyPalette = AppPalette(
  // Primary in light mode (text-safe lime) and accents.
  violet: Color(0xFF4D7C0F),
  indigo: Color(0xFF0E7490),
  sky: Color(0xFF22D3EE),
  mint: Color(0xFF10C98A),
  pink: Color(0xFFFF4D7D),
  gold: Color(0xFFFFB020),
  income: Color(0xFF16A34A),
  expense: Color(0xFFF43F5E),
  transfer: Color(0xFF0EA5E9),
  primaryDark: Color(0xFFC6F135),
  heroGradient: [Color(0xFF111827), Color(0xFF0E7490), Color(0xFF4D7C0F)],
  groundLight: [Color(0xFFF4F5EE), Color(0xFFEEF6F4)],
  groundDark: [Color(0xFF07080D), Color(0xFF0B0F14)],
  surfaceLight: Color(0xFFFCFDF8),
  surfaceDark: Color(0xFF12141D),
);
