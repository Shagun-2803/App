import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'providers/theme_provider.dart';
import 'providers/vehicle_provider.dart';
import 'providers/alert_provider.dart';
import 'providers/ride_provider.dart';
import 'providers/geofence_provider.dart';
import 'services/notification_service.dart';
import 'features/splash/splash_screen.dart';
import 'features/home/home_screen.dart';
import 'features/tracking/tracking_screen.dart';
import 'features/control/control_screen.dart';
import 'features/geofence/geofence_screen.dart';
import 'features/history/history_screen.dart';
import 'features/alerts/alerts_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/chat/chat_screen.dart';
import 'providers/chat_provider.dart';
import 'providers/profile_provider.dart';
import 'features/profile/profile_screen.dart';
import 'services/demo_seeder.dart';


// Required: background FCM handler must be registered before runApp
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // TODO: Handle background FCM messages
  // Keep this minimal — runs in a separate isolate
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // TODO: Initialize Firebase — requires google-services.json (Android)
  //       and GoogleService-Info.plist (iOS) in the respective directories
  // await Firebase.initializeApp();
  // FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Initialize notification service
  // TODO: Uncomment after Firebase is configured
  // await NotificationService().init();

  runApp(const VaorianApp());
}

class VaorianApp extends StatelessWidget {
  const VaorianApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Theme — must come first so other screens can read it
        ChangeNotifierProvider(create: (_) => ThemeProvider()),

        // Vehicle — core state, created once and lives for app lifetime
        ChangeNotifierProvider(create: (_) => VehicleProvider()),

        // Secondary providers
        ChangeNotifierProvider(create: (_) => AlertProvider()),
        ChangeNotifierProvider(create: (_) => RideProvider()),
        ChangeNotifierProvider(create: (_) => GeofenceProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            DemoSeeder.seed(
              alerts:   context.read<AlertProvider>(),
              rides:    context.read<RideProvider>(),
              geofence: context.read<GeofenceProvider>(),
            );
          });
          return MaterialApp(
            title: 'Valorian EV',
            debugShowCheckedModeBanner: false,
            theme:      AppTheme.light,
            darkTheme:  AppTheme.dark,
            themeMode:  themeProvider.isDark
                ? ThemeMode.dark
                : ThemeMode.light,

            // ── Routes ─────────────────────────
            initialRoute: '/splash',
            routes: {
              '/splash':   (_) => const SplashScreen(),
              '/home':     (_) => const HomeScreen(),
              '/tracking': (_) => const TrackingScreen(),
              '/control':  (_) => const ControlScreen(),
              '/geofence': (_) => const GeofenceScreen(),
              '/history':  (_) => const HistoryScreen(),
              '/alerts':   (_) => const AlertsScreen(),
              '/settings': (_) => const SettingsScreen(),
              '/chat': (_) => const ChatScreen(),
              '/profiles': (_) => const ProfileScreen(),
            },

            // ── Page transition ────────────────
            onGenerateRoute: (settings) {
              // Default slide transition for all named routes
              final route = routes[settings.name];
              if (route == null) return null;
              return PageRouteBuilder(
                settings: settings,
                pageBuilder: (c, a, b) =>
                    routes[settings.name]!(c),
                transitionsBuilder: (c, a, b, child) =>
                    SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(1, 0),
                        end: Offset.zero,
                      ).animate(CurvedAnimation(
                        parent: a, curve: Curves.easeInOut)),
                      child: child,
                    ),
              );
            },
          );
        },
      ),
    );
  }

  // Named route map (used by onGenerateRoute)
  static final routes = <String, WidgetBuilder>{
    '/splash':   (_) => const SplashScreen(),
    '/home':     (_) => const HomeScreen(),
    '/tracking': (_) => const TrackingScreen(),
    '/control':  (_) => const ControlScreen(),
    '/geofence': (_) => const GeofenceScreen(),
    '/history':  (_) => const HistoryScreen(),
    '/alerts':   (_) => const AlertsScreen(),
    '/settings': (_) => const SettingsScreen(),
    '/chat':     (_) => const ChatScreen(),      // ← add this
    '/profiles': (_) => const ProfileScreen(),

  };
}
