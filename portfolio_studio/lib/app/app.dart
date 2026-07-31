import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../presentation/dashboard/dashboard_screen.dart';

/// Portfolio Studio's OWN light/dark chrome — a completely different concern
/// from the portfolio site's 34-preset theme system (architecture doc §3:
/// "app theme" vs "site theme"). Nothing here ever touches `site-config.json`.
class PortfolioStudioApp extends ConsumerWidget {
  const PortfolioStudioApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const seed = Color(0xFF6C5CE7);
    return MaterialApp(
      title: 'Portfolio Studio',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: seed, useMaterial3: true, brightness: Brightness.light),
      darkTheme: ThemeData(colorSchemeSeed: seed, useMaterial3: true, brightness: Brightness.dark),
      themeMode: ThemeMode.system,
      home: const DashboardScreen(),
    );
  }
}
