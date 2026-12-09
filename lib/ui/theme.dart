import 'package:flutter/material.dart';

import 'tokens.dart';

ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: Tk.brand,
    onPrimary: Tk.onBrand,
    secondary: Tk.brand,
    onSecondary: Tk.onBrand,
    error: Tk.bad,
    onError: Colors.white,
    surface: Tk.card,
    onSurface: Tk.ink,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Tk.paper,
    textTheme: const TextTheme(
      headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Tk.ink, height: 1.3),
      titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Tk.ink, height: 1.3),
      titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Tk.ink, height: 1.35),
      bodyLarge: TextStyle(fontSize: 16, color: Tk.ink, height: 1.5),
      bodyMedium: TextStyle(fontSize: 15, color: Tk.ink, height: 1.5),
      bodySmall: TextStyle(fontSize: 13, color: Tk.inkSoft, height: 1.45),
      labelLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
    dividerColor: Tk.line,
  );
}
