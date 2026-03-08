import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/splash_screen.dart';
import 'screens/role_selection_screen.dart';
import 'screens/login_screen.dart';
import 'screens/driver_login_screen.dart';
import 'screens/driver_dashboard_screen.dart';
import 'screens/driver_trip_screen.dart';
import 'screens/driver_route_selection_screen.dart';
import 'screens/saved_routes_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/tickets_screen.dart';
import 'screens/stop_details_screen.dart';
import 'screens/live_bus_tracking_screen.dart';
import 'screens/otp_screen.dart';
import 'screens/main_navigation.dart';
import 'utils/theme_controller.dart';
import 'screens/privacy_policy_screen.dart';
import 'screens/help_support_screen.dart';
import 'screens/about_app_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    debugPrint('main(): initializing Firebase...');
    await Firebase.initializeApp();
    debugPrint('main(): Firebase initialized');
    await ThemeController.load();
    runApp(const BharatRideApp());
  } catch (e, st) {
    debugPrint('main(): Firebase init failed $e');
    debugPrintStack(stackTrace: st);
    await ThemeController.load();
    runApp(BharatRideApp(initError: e.toString()));
  }
}

class BharatRideApp extends StatelessWidget {
  const BharatRideApp({super.key, this.initError});

  final String? initError;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.notifier,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'BharatRide',
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
            scaffoldBackgroundColor: const Color(0xFFF7F9FC),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue, brightness: Brightness.dark),
          ),
          home: SplashScreen(initError: initError),
          routes: {
            '/role': (context) => const RoleSelectionScreen(),
            '/login': (context) => const LoginScreen(),
            '/otp': (context) {
              final args = ModalRoute.of(context)?.settings.arguments;
              if (args is Map && args['verificationId'] is String && args['phoneNumber'] is String) {
                return OtpScreen(
                  verificationId: args['verificationId'] as String,
                  phoneNumber: args['phoneNumber'] as String,
                  resendToken: args['resendToken'] is int ? args['resendToken'] as int : null,
                );
              }
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('OTP route missing arguments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        const Text('Pass verificationId and phoneNumber in settings.arguments.'),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Go Back'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
            '/home': (context) => const MainNavigation(),
            '/notifications': (context) => const NotificationsScreen(),
            '/tickets': (context) => const TicketsScreen(),
            '/saved-routes': (context) => const SavedRoutesScreen(),
            '/privacy': (context) => const PrivacyPolicyScreen(),
            '/help': (context) => const HelpSupportScreen(),
            '/about': (context) => const AboutAppScreen(),
            '/stop-details': (context) {
              final args = ModalRoute.of(context)?.settings.arguments;
              final stopName = (args is String && args.trim().isNotEmpty) ? args : 'Bus Stop';
              return StopDetailsScreen(stopName: stopName);
            },
            '/live-tracking': (context) {
              final args = ModalRoute.of(context)?.settings.arguments;
              String busNumber = '23A';
              String? stopName;

              if (args is Map) {
                final bn = args['busNumber'];
                final sn = args['stopName'];
                if (bn is String && bn.trim().isNotEmpty) busNumber = bn;
                if (sn is String && sn.trim().isNotEmpty) stopName = sn;
              }

              return LiveBusTrackingScreen(busNumber: busNumber, stopName: stopName);
            },
            '/driver-login': (context) => const DriverLoginScreen(),
            '/driver-dashboard': (context) => const DriverDashboardScreen(),
            '/driver-route-select': (context) => const DriverRouteSelectionScreen(),
            '/driver-trip': (context) {
              final args = ModalRoute.of(context)?.settings.arguments;
              final routeName = (args is String && args.trim().isNotEmpty)
                  ? args
                  : '23A — Airport → Vidyavihar';
              return DriverTripScreen(routeName: routeName);
            },
          },
        );
      },
    );
  }
}
