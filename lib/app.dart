import 'package:flutter/material.dart';
import 'screens/auth_gate.dart';
import 'theme/app_theme.dart';

class SpookyApp extends StatelessWidget {
  const SpookyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spooky',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const AuthGate(),
    );
  }
}
