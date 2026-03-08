import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../services/local_storage.dart';

class DriverTripScreen extends StatefulWidget {
  final String routeName;

  const DriverTripScreen({super.key, required this.routeName});

  @override
  State<DriverTripScreen> createState() => _DriverTripScreenState();
}

class _DriverTripScreenState extends State<DriverTripScreen> {
  bool isTripActive = false;
  bool _sharing = false;
  String? _status;
  final TextEditingController _searchCtrl = TextEditingController();
  List<Map<String, String>> _allRoutes = [];
  List<Map<String, String>> _filtered = [];
  Map<String, String>? _selected;

  @override
  void initState() {
    super.initState();
    _loadRoutes();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRoutes() async {
    try {
      final raw = await rootBundle.loadString('assets/osm/334186982-BEST-Bus-Route_yourgpt.json');
      final list = (jsonDecode(raw) as List).whereType<Map<String, dynamic>>().map((m) => {
            'number': (m['BUS NUMBER'] ?? '').toString(),
            'from': (m['FROM (source)'] ?? '').toString(),
            'to': (m['TO (destination)'] ?? '').toString(),
          }).where((m) => m['number']!.isNotEmpty).toList();
      setState(() {
        _allRoutes = list;
        _filtered = list;
      });
    } catch (e) {
      setState(() => _status = 'Failed to load routes');
    }
  }

  void _filter(String q) {
    final query = q.toLowerCase();
    setState(() {
      _filtered = _allRoutes.where((m) => m['number']!.toLowerCase().contains(query)).toList();
    });
  }

  Future<void> _toggleTrip() async {
    if (_selected == null) {
      setState(() => _status = 'Select a route first');
      return;
    }
    if (isTripActive) {
      await LocalStorage.clearDriverLive();
      setState(() {
        isTripActive = false;
        _status = 'Trip ended';
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Trip Ended 🛑')));
      return;
    }
    setState(() => _sharing = true);
    try {
      final pos = await _getPosition();
      if (pos == null) return;
      await LocalStorage.setDriverLive({
        'route': _selected!['number'],
        'number': _selected!['number'],
        'from': _selected!['from'],
        'to': _selected!['to'],
        'lat': pos.latitude,
        'lng': pos.longitude,
        'ts': DateTime.now().toIso8601String(),
      });
      setState(() {
        isTripActive = true;
        _status = 'Sharing live location';
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Trip Started 🚍')));
    } finally {
      setState(() => _sharing = false);
    }
  }

  Future<Position?> _getPosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _status = 'Location services disabled');
      return null;
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever || permission == LocationPermission.denied) {
      setState(() => _status = 'Location permission denied');
      return null;
    }
    return Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  }

  @override
  Widget build(BuildContext context) {
    final selectedRoute = _selected;
    return Scaffold(
      appBar: AppBar(title: const Text('Live Trip')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _searchCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Search bus number',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: _filter,
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 140,
                  child: _filtered.isEmpty
                      ? const Center(child: Text('No routes'))
                      : ListView.separated(
                          itemCount: _filtered.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final r = _filtered[index];
                            final selected = selectedRoute != null && selectedRoute['number'] == r['number'];
                            return ListTile(
                              title: Text('Bus ${r['number']}'),
                              subtitle: Text('${r['from']} → ${r['to']}'),
                              trailing: selected ? const Icon(Icons.check, color: Colors.green) : null,
                              onTap: () => setState(() => _selected = r),
                            );
                          },
                        ),
                ),
                if (selectedRoute != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    child: ListTile(
                      title: Text('Selected: Bus ${selectedRoute['number']}'),
                      subtitle: Text('${selectedRoute['from']} → ${selectedRoute['to']}'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                Container(
                  color: Colors.grey.shade300,
                  child: const Center(
                    child: Text(
                      'Map will appear here',
                      style: TextStyle(fontSize: 18, color: Colors.black54),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 30,
                  left: 20,
                  right: 20,
                  child: Column(
                    children: [
                      if (_status != null) ...[
                        Text(_status!, style: const TextStyle(color: Colors.white)),
                        const SizedBox(height: 8),
                      ],
                      ElevatedButton.icon(
                        icon: _sharing
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : Icon(isTripActive ? Icons.stop : Icons.play_arrow),
                        label: Text(isTripActive ? 'End Trip' : 'Start & Share Live Location'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: isTripActive ? Colors.red : Colors.green,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _sharing ? null : _toggleTrip,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
