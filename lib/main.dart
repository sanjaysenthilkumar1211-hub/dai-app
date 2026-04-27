import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'data/local/hive_storage.dart';
import 'data/services/notification_service.dart';
import 'data/services/usage_channel_service.dart';
import 'domain/repository/behavior_repository.dart';
import 'presentation/providers/dashboard_provider.dart';
import 'presentation/providers/emotion_provider.dart';
import 'presentation/providers/insights_provider.dart';
import 'presentation/providers/theme_provider.dart';
import 'presentation/screens/permission_screen.dart';
import 'providers/avatar_provider.dart';
import 'providers/behavior_visual_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── Initialise storage & notifications ───────────────────────
  final storage = HiveStorage();
  await storage.init();

  final notifications = NotificationService();
  await notifications.init();

  // ── Wire up services → repository ────────────────────────────
  final usageService = UsageChannelService();
  final repository = BehaviorRepository(
    usageService: usageService,
    storage: storage,
    notificationService: notifications,
  );

  runApp(DAIApp(repository: repository, storage: storage));
}

class DAIApp extends StatelessWidget {
  final BehaviorRepository repository;
  final HiveStorage storage;

  const DAIApp({super.key, required this.repository, required this.storage});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(storage: storage),
        ),
        ChangeNotifierProvider(
          create: (_) => BehaviorVisualState(),
        ),
        ChangeNotifierProvider(
          create: (_) => DashboardProvider(repository: repository),
        ),
        ChangeNotifierProvider(
          create: (_) => InsightsProvider(repository: repository),
        ),
        ChangeNotifierProvider(
          create: (_) => EmotionProvider(repository: repository),
        ),
        ChangeNotifierProvider(
          create: (_) => AvatarProvider(storage: storage),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'DAI PREDICTOR',
            debugShowCheckedModeBanner: false,
            theme: DAITheme.lightTheme,
            darkTheme: DAITheme.darkTheme,
            themeMode: themeProvider.themeMode,
            home: const PermissionScreen(),
          );
        },
      ),
    );
  }
}
