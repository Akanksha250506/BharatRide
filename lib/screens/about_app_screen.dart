import 'package:flutter/material.dart';

class AboutAppScreen extends StatelessWidget {
  const AboutAppScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About App')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text('BharatRide', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
            SizedBox(height: 8),
            Text('Version 1.0.0'),
            SizedBox(height: 16),
            Text('BharatRide helps you search buses, track live locations, plan routes, and send SOS alerts with your live location.'),
            SizedBox(height: 16),
            Text('Features', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            SizedBox(height: 8),
            Text('• Bus search by number and stops\n• Live map tracking\n• Saved routes\n• SOS with location sharing'),
          ],
        ),
      ),
    );
  }
}

