import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Policy')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: const [
            Text('Your Data', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            SizedBox(height: 8),
            Text('We collect only the data needed to provide routes, tickets, and safety features. Location is used to show nearby stops and share with SOS when you choose.'),
            SizedBox(height: 16),
            Text('Storage', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            SizedBox(height: 8),
            Text('Profile and saved routes are stored on your device or our servers as needed for syncing. You can clear data by logging out or uninstalling the app.'),
            SizedBox(height: 16),
            Text('Sharing', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            SizedBox(height: 8),
            Text('We never sell your data. SOS shares your location only with the contacts you choose.'),
            SizedBox(height: 16),
            Text('Contact', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            SizedBox(height: 8),
            Text('Questions? Email support@bharatride.app'),
          ],
        ),
      ),
    );
  }
}

