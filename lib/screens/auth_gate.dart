import 'package:flutter/material.dart';
import '../models/auth_user.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'home_shell.dart';
import 'onboarding_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<AuthUser?> _session;

  @override
  void initState() {
    super.initState();
    _session = AuthService.instance.getSession();
  }

  void _retry() {
    setState(() => _session = AuthService.instance.getSession());
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<AuthUser?>(
    future: _session,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator(color: AppTheme.lavender)),
        );
      }
      if (snapshot.hasError) {
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 38, color: AppTheme.lavender),
                    const SizedBox(height: 15),
                    const Text('Can’t reach Spooky right now',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 8),
                    const Text('Check your internet connection and try again.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.muted, height: 1.5)),
                    const SizedBox(height: 18),
                    FilledButton(onPressed: _retry, child: const Text('Try again')),
                  ],
                ),
              ),
            ),
          ),
        );
      }
      final user = snapshot.data;
      if (user != null) return HomeShell(currentUserName: user.name);
      return const OnboardingScreen();
    },
  );
}
