import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'live_map_screen.dart';
import 'sos_screen.dart';
import 'profile_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  // Cache created screens so we keep state after first creation
  final Map<int, Widget> _screenCache = {};

  Widget _buildScreen(int index) {
    if (_screenCache.containsKey(index)) return _screenCache[index]!;
    late final Widget screen;
    switch (index) {
      case 0:
        screen = const HomeScreen();
        break;
      case 1:
        screen = const LiveMapScreen();
        break;
      case 2:
        screen = const SosScreen();
        break;
      case 3:
        screen = const ProfileScreen();
        break;
      default:
        screen = const SizedBox.shrink();
    }
    _screenCache[index] = screen;
    return screen;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: List.generate(4, (i) => _buildScreen(i)),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        indicatorColor: Colors.blue.withOpacity(0.15),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'Live Map'),
          NavigationDestination(
            icon: Icon(Icons.warning_amber_rounded, color: Colors.red),
            selectedIcon: Icon(Icons.warning_amber_rounded, color: Colors.red),
            label: 'SOS',
          ),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

