import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'ui/controller.dart';
import 'ui/setup_screen.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';

class CafeManagerApp extends StatelessWidget {
  const CafeManagerApp({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مدير الكافيه',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => controller.profile == null ? SetupScreen(controller: controller) : Shell(controller: controller),
      ),
    );
  }
}
