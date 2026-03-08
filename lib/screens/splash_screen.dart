import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' show ClientException;

import '../services/api_service.dart';
import '../services/local_storage.dart';
import '../utils/error_handler.dart';
import 'driver_dashboard_screen.dart';
import 'main_navigation.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.initError});

  final String? initError;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  String? _fatalError;

  @override
  void initState() {
    super.initState();
    debugPrint('SplashScreen: initState');
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
    _controller.forward();

    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      debugPrint('SplashScreen: bootstrap start');
      // Surface init error from main immediately.
      if (widget.initError != null) {
        debugPrint('SplashScreen: initError from main ${widget.initError}');
        setState(() => _fatalError = widget.initError);
        await Future.delayed(const Duration(seconds: 2));
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/role');
        return;
      }

      // Short delay to avoid blocking frame build and show splash.
      await Future.delayed(const Duration(seconds: 2));

      final user = FirebaseAuth.instance.currentUser;
      debugPrint('SplashScreen: currentUser ${user?.uid}');
      if (user == null) {
        if (!mounted) return;
        debugPrint('SplashScreen: no user, navigating to role selection');
        Navigator.pushReplacementNamed(context, '/role');
        return;
      }

      await user.getIdToken(true);
      debugPrint('SplashScreen: token refreshed, syncing user');
      try {
        final synced = await ApiService().syncUser();
        final role = (synced['role'] as String?) ?? 'passenger';
        await LocalStorage.setRole(role);
        debugPrint('SplashScreen: role=$role, navigating');
        if (!mounted) return;
        if (role == 'driver') {
          debugPrint('SplashScreen: go driver dashboard');
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const DriverDashboardScreen()),
          );
        } else {
          debugPrint('SplashScreen: go home');
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const MainNavigation()),
          );
        }
        return;
      } on SocketException catch (e) {
        debugPrint('SplashScreen: backend unreachable (socket): $e');
      } on ClientException catch (e) {
        debugPrint('SplashScreen: backend unreachable (client): $e');
      } catch (e) {
        debugPrint('SplashScreen: syncUser other error: $e');
      }
      // Fallback when sync fails: proceed as passenger without blocking.
      await LocalStorage.setRole('passenger');
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigation()),
      );
    } catch (e, st) {
      debugPrint('SplashScreen: error $e');
      debugPrintStack(stackTrace: st);
      setState(() => _fatalError = 'Something went wrong');
      if (!mounted) return;
      ErrorHandler.handleError(context, e);
      Navigator.pushReplacementNamed(context, '/role');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.directions_bus_rounded, size: 80, color: Colors.blue),
                const SizedBox(height: 16),
                const Text(
                  'BharatRide',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Smart Bus Tracking',
                  style: TextStyle(fontSize: 16, color: Colors.black54),
                ),
                if (_fatalError != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _fatalError!,
                    style: const TextStyle(color: Colors.redAccent),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text('Redirecting...',
                      style: TextStyle(color: Colors.black54)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
