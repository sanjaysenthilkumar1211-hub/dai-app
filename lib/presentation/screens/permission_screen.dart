import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/nav_shell.dart';

/// Gate screen that redirects to [NavShell] once permission is granted.
class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() =>
      context.read<DashboardProvider>().checkPermission();

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (context, p, _) {
        if (p.hasPermission) return const NavShell();

        return Scaffold(
          backgroundColor: DAITheme.background,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: DAITheme.primary.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child:
                        const Text('⚡', style: TextStyle(fontSize: 56)),
                  ),
                  const SizedBox(height: 32),
                  Text('Digital Wellness',
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(
                              color: DAITheme.textPrimary,
                              fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text(
                      'Your Phone Usage Health Monitor',
                      style: TextStyle(color: DAITheme.textSecondary),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 40),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(children: [
                        const Icon(Icons.security,
                            color: DAITheme.primary, size: 36),
                        const SizedBox(height: 12),
                        const Text('We Need Your Permission',
                            style: TextStyle(
                                color: DAITheme.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        const Text(
                          'To track your phone habits and help you '
                          'build healthier screen time patterns, we '
                          'need access to your app usage data.\n\n'
                          '🔒 Your data stays on your phone. '
                          'Nothing is sent anywhere.',
                          style: TextStyle(
                              color: DAITheme.textSecondary,
                              height: 1.5),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: p.requestPermission,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: DAITheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(12)),
                            ),
                            child: const Text('Grant Permission',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
