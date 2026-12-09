/// Design tokens of Café Manager (the PRODUCT identity). The café's own colour only tints the header band and the reports.
/// Direction: warm, calm, "paper ledger" - cream paper, espresso ink, copper accent. Numbers are the heroes.
library;

import 'package:flutter/material.dart';

class Tk {
  const Tk._();

  // Surfaces
  static const paper = Color(0xFFFAF6F0);
  static const card = Color(0xFFFFFFFF);
  static const sunken = Color(0xFFF1E9DF);
  static const line = Color(0xFFE2D6C7);

  // Ink (contrast on paper: ink 15:1, soft 7:1)
  static const ink = Color(0xFF211B17);
  static const inkSoft = Color(0xFF5B4F46);

  // Brand: espresso copper (white on it 8.3:1)
  static const brand = Color(0xFF7A4326);
  static const onBrand = Color(0xFFFFFFFF);
  static const brandSoft = Color(0xFFF0DFD2);

  // Status. Always paired with an icon and a word, never colour alone.
  static const good = Color(0xFF1B6B3A);
  static const goodSoft = Color(0xFFDDF0E3);
  static const bad = Color(0xFFB3261E);
  static const badSoft = Color(0xFFF9DEDC);
  static const warn = Color(0xFF8A5300);
  static const warnSoft = Color(0xFFFFEBC7);

  // Spacing
  static const s4 = 4.0;
  static const s8 = 8.0;
  static const s12 = 12.0;
  static const s16 = 16.0;
  static const s24 = 24.0;

  static const radius = 14.0;
  static const minTouch = 48.0;

  /// Readable text colour on a background (white or ink) using contrast, for the café's own accent colour.
  static Color onColor(Color bg) => bg.computeLuminance() > 0.45 ? ink : Colors.white;
}
