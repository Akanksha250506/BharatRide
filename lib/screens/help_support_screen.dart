import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  Future<void> _openEmail() async {
    final uri = Uri(scheme: 'mailto', path: 'support@bharatride.app', query: 'subject=Support Request');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openSms() async {
    final uri = Uri.parse('sms:+919000000000?body=Hi%20BharatRide%20Support');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('How can we help?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 8),
            const Text('Contact us if you have issues with OTP, routes, payments, or SOS.'),
            const SizedBox(height: 24),
            Card(
              child: ListTile(
                leading: const Icon(Icons.email_outlined),
                title: const Text('Email support'),
                subtitle: const Text('support@bharatride.app'),
                onTap: _openEmail,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: const Icon(Icons.sms_outlined),
                title: const Text('Text support'),
                subtitle: const Text('+91 90000 00000'),
                onTap: _openSms,
              ),
            ),
            const SizedBox(height: 24),
            const Text('FAQ', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 8),
            const Text('• OTP not arriving? Use a stable network and try once per minute.\n• Routes not loading? Check internet or try another base URL on the same Wi‑Fi.\n• SOS failed? Allow location and SMS permissions.')
          ],
        ),
      ),
    );
  }
}

