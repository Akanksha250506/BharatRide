import 'package:flutter/material.dart';
import 'notifications_screen.dart';
import '../utils/theme_controller.dart';
import 'privacy_policy_screen.dart';
import 'help_support_screen.dart';
import 'about_app_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _darkMode = false;
  bool _notifications = true;

  @override
  void initState() {
    super.initState();
    _darkMode = ThemeController.notifier.value == ThemeMode.dark;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _settingCard(
              icon: Icons.dark_mode,
              title: 'Dark Mode',
              subtitle: 'Reduce eye strain at night',
              trailing: Switch(
                value: _darkMode,
                onChanged: (val) {
                  setState(() => _darkMode = val);
                  ThemeController.setDark(val);
                },
              ),
            ),
            const SizedBox(height: 12),
            _settingCard(
              icon: Icons.language,
              title: 'Language',
              subtitle: 'Choose app language',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Text('English'),
                  SizedBox(width: 6),
                  Icon(Icons.chevron_right),
                ],
              ),
              onTap: () {},
            ),
            const SizedBox(height: 12),
            _settingCard(
              icon: Icons.notifications,
              title: 'Notifications',
              subtitle: 'Enable bus alerts and arrival reminders',
              trailing: Switch(
                value: _notifications,
                onChanged: (val) => setState(() => _notifications = val),
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                );
              },
            ),
            const SizedBox(height: 16),
            _settingCard(
              icon: Icons.privacy_tip,
              title: 'Privacy Policy',
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()));
              },
            ),
            const SizedBox(height: 12),
            _settingCard(
              icon: Icons.help_outline,
              title: 'Help & Support',
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpSupportScreen()));
              },
            ),
            const SizedBox(height: 12),
            _settingCard(
              icon: Icons.info_outline,
              title: 'About App',
              subtitle: 'Version 1.0.0',
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutAppScreen()));
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _settingCard({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 2,
      shadowColor: const Color.fromRGBO(0, 0, 0, 0.08),
      child: ListTile(
        leading: Icon(icon, color: Colors.blue),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: subtitle != null ? Text(subtitle) : null,
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }
}
