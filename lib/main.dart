import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'core/constants.dart';
import 'core/db_init.dart';
import 'core/theme.dart';
import 'screens/home_screen.dart';

void main() {
  // Wajib agar riwayat SQLite juga jalan di Windows/Linux/Web.
  initDatabaseFactory();
  runApp(const AirQualityApp());
}

class AirQualityApp extends StatelessWidget {
  const AirQualityApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light, // tema terpusat dari core/theme.dart
      // Di Web/desktop, izinkan scroll & pull-to-refresh dengan seret mouse.
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
      ),
      home: const HomeScreen(),
    );
  }
}
