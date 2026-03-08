import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'live_map_screen.dart';
import '../services/local_storage.dart';

class SosScreen extends StatefulWidget {
  const SosScreen({super.key});

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen> {
  bool _sending = false;
  String? _status;

  final List<Map<String, String>> _contacts = [];

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    final saved = await LocalStorage.getSosContacts();
    setState(() {
      _contacts
        ..clear()
        ..addAll(saved);
    });
  }

  Future<void> _persistContacts() async {
    await LocalStorage.setSosContacts(_contacts);
  }

  Future<Position?> _getPosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _status = 'Location services are disabled.');
      return null;
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => _status = 'Location permission denied.');
        return null;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      setState(() => _status = 'Location permission permanently denied.');
      return null;
    }
    return Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  }

  Future<void> _sendSos() async {
    if (_sending) return;
    setState(() {
      _sending = true;
      _status = null;
    });
    try {
      final position = await _getPosition();
      if (position == null) return;
      final lat = position.latitude;
      final lng = position.longitude;
      final mapsUrl = 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
      final body = Uri.encodeComponent('EMERGENCY! I need help. My live location: $mapsUrl');
      final recipients = _contacts.map((c) => c['phone'] ?? '').where((p) => p.isNotEmpty).join(',');
      final uri = Uri.parse('sms:$recipients?body=$body');
      final can = await canLaunchUrl(uri);
      if (!can) {
        setState(() => _status = 'Cannot open SMS app.');
        return;
      }
      await launchUrl(uri);
      setState(() => _status = 'SOS prepared in your SMS app.');
    } catch (e) {
      setState(() => _status = 'Failed to send SOS: $e');
    } finally {
      setState(() => _sending = false);
    }
  }

  Future<void> _addContact() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Emergency Contact'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Phone number'),
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) return;
                Navigator.pop(context, {
                  'name': nameCtrl.text.trim(),
                  'phone': phoneCtrl.text.trim(),
                });
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    if (result != null) {
      setState(() => _contacts.add(result));
      await _persistContacts();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SOS')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addContact,
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Add Contact'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            Center(
              child: FilledButton(
                onPressed: _sending ? null : _sendSos,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 32),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(100),
                  ),
                  textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                child: _sending
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('SOS'),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                _status ?? 'Tap to send emergency alert with your location to contacts',
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 24),
            const Text('Emergency Contacts', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Expanded(
              child: _contacts.isEmpty
                  ? const Center(child: Text('No emergency contacts. Tap Add Contact.'))
                  : ListView.separated(
                      itemCount: _contacts.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final contact = _contacts[index];
                        return ListTile(
                          leading: const Icon(Icons.contact_phone_outlined),
                          title: Text(contact['name'] ?? ''),
                          subtitle: Text(contact['phone'] ?? ''),
                          trailing: Wrap(
                            spacing: 8,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.call),
                                onPressed: () => launchUrl(Uri.parse('tel:${contact['phone']}')),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () async {
                                  setState(() => _contacts.removeAt(index));
                                  await _persistContacts();
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
