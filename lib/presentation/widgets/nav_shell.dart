import 'package:flutter/material.dart';

import '../../animations/neural_background.dart';
import '../../core/theme.dart';
import '../../theme/neural_theme.dart';
import '../screens/advanced_screen.dart';
import '../screens/behavior_screen.dart';
import '../screens/coach_screen.dart';
import '../screens/home_screen.dart';
import '../screens/insights_screen.dart';
import '../screens/prediction_screen.dart';

/// Bottom‑nav shell that hosts the six main screens.
class NavShell extends StatefulWidget {
  const NavShell({super.key});

  @override
  State<NavShell> createState() => _NavShellState();
}

class _NavShellState extends State<NavShell> {
  int _index = 0;

  final _screens = const [
    HomeScreen(),
    BehaviorScreen(),
    InsightsScreen(),
    PredictionScreen(),
    AdvancedScreen(),
    CoachScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      decoration: const BoxDecoration(gradient: NeuralTheme.backgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            // Layer 1 – Neural ambient background
            const Positioned.fill(child: NeuralBackground()),
            // Main screens
            IndexedStack(index: _index, children: _screens),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3), blurRadius: 10),
            ],
          ),
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            backgroundColor: colorScheme.surface,
            indicatorColor: DAITheme.primary.withValues(alpha: 0.2),
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard, color: DAITheme.primary),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.hub_outlined),
                selectedIcon: Icon(Icons.hub, color: DAITheme.primary),
                label: 'Behavior',
              ),
              NavigationDestination(
                icon: Icon(Icons.insights_outlined),
                selectedIcon: Icon(Icons.insights, color: DAITheme.primary),
                label: 'Summary',
              ),
              NavigationDestination(
                icon: Icon(Icons.trending_up_outlined),
                selectedIcon:
                    Icon(Icons.trending_up, color: DAITheme.primary),
                label: 'Forecast',
              ),
              NavigationDestination(
                icon: Icon(Icons.auto_awesome_outlined),
                selectedIcon:
                    Icon(Icons.auto_awesome, color: DAITheme.primary),
                label: 'Advanced',
              ),
              NavigationDestination(
                icon: Icon(Icons.psychology_outlined),
                selectedIcon:
                    Icon(Icons.psychology, color: DAITheme.primary),
                label: 'Coach',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
