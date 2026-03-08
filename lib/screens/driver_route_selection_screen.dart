import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/geojson_service.dart';

class DriverRouteSelectionScreen extends StatefulWidget {
  const DriverRouteSelectionScreen({super.key});

  @override
  State<DriverRouteSelectionScreen> createState() =>
      _DriverRouteSelectionScreenState();
}

class _DriverRouteSelectionScreenState
    extends State<DriverRouteSelectionScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<Map<String, String>> _all = [];
  List<Map<String, String>> _filtered = [];
  bool _loading = true;
  String? _error;

  // Active trip state
  bool _isSharingLocation = false;
  bool _startingTrip = false;
  Map<String, String>? _activeRoute;
  Timer? _locationTimer;
  String? _activeDocId;

  @override
  void initState() {
    super.initState();
    _loadRoutes();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _locationTimer?.cancel();
    super.dispose();
  }

  String _normalizeBusNumber(String? bus) {
    if (bus == null) return '';
    return bus.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  Future<void> _loadRoutes() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await GeoJsonService.loadBusRoutes();
      final List<Map<String, String>> list = raw
          .map((m) => {
                'number': m['BUS NUMBER'] ?? '',
                'from': m['FROM (source)'] ?? '',
                'to': m['TO (destination)'] ?? '',
              })
          .where((m) => (m['number'] ?? '').isNotEmpty)
          .toList();
      setState(() {
        _all = list;
        _filtered = List.from(_all);
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load routes';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  void _filter(String q) {
    final lower = q.toLowerCase();
    setState(() {
      if (lower.isEmpty) {
        _filtered = List.from(_all);
      } else {
        _filtered = _all.where((m) {
          final number = (m['number'] ?? '').toLowerCase();
          final from = (m['from'] ?? '').toLowerCase();
          final to = (m['to'] ?? '').toLowerCase();
          return number.contains(lower) ||
              from.contains(lower) ||
              to.contains(lower);
        }).toList();
      }
    });
  }

  Future<Position?> _getPosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location services disabled')),
        );
      }
      return null;
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever ||
        permission == LocationPermission.denied) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission denied')),
        );
      }
      return null;
    }
    return Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high);
  }

  Future<void> _startSharing(Map<String, String> route) async {
    setState(() => _startingTrip = true);
    try {
      final pos = await _getPosition();
      if (pos == null) return;

      final docId = _normalizeBusNumber(route['number']);
      final firestore = FirebaseFirestore.instance;

      await firestore.collection('live_locations').doc(docId).set({
        'route': route['number'],
        'number': route['number'],
        'from': route['from'],
        'to': route['to'],
        'lat': pos.latitude,
        'lng': pos.longitude,
        'ts': DateTime.now().toIso8601String(),
        'id': docId,
      });

      _activeDocId = docId;
      _activeRoute = route;

      // Start periodic location updates every 5 seconds
      _locationTimer?.cancel();
      _locationTimer =
          Timer.periodic(const Duration(seconds: 5), (timer) async {
        final position = await _getPosition();
        if (position != null && _activeDocId != null) {
          try {
            await firestore
                .collection('live_locations')
                .doc(_activeDocId)
                .update({
              'lat': position.latitude,
              'lng': position.longitude,
              'ts': DateTime.now().toIso8601String(),
            });
          } catch (e) {
            debugPrint('Error updating live location: $e');
          }
        }
      });

      setState(() {
        _isSharingLocation = true;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Started sharing location for Bus ${route['number']} 🚍')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start sharing: $e')),
        );
      }
    } finally {
      setState(() => _startingTrip = false);
    }
  }

  Future<void> _stopSharing() async {
    _locationTimer?.cancel();
    if (_activeDocId != null) {
      try {
        await FirebaseFirestore.instance
            .collection('live_locations')
            .doc(_activeDocId)
            .delete();
      } catch (e) {
        debugPrint('Error deleting live location: $e');
      }
    }
    setState(() {
      _isSharingLocation = false;
      _activeRoute = null;
      _activeDocId = null;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stopped sharing location 🛑')),
      );
    }
  }

  Future<void> _onRouteTapped(Map<String, String> route) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Start sharing location?'),
        content: Text(
            'Bus ${route['number']} — ${route['from']} → ${route['to']}\n\nYour live location will be visible to all passengers.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Start Sharing'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _startSharing(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSharingLocation,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final stop = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Stop sharing?'),
            content: const Text(
                'Going back will stop sharing your live location with passengers.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Stay')),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style:
                    ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Stop & Go Back'),
              ),
            ],
          ),
        );
        if (stop == true && context.mounted) {
          await _stopSharing();
          if (context.mounted) Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isSharingLocation
              ? 'Live Trip Active'
              : 'Select Bus to Start'),
        ),
        body: _isSharingLocation
            ? _buildActiveTripUI()
            : _buildRouteListUI(),
      ),
    );
  }

  Widget _buildActiveTripUI() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.share_location, size: 80, color: Colors.green),
            const SizedBox(height: 24),
            Text(
              'Sharing Live Location',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.directions_bus,
                            color: Colors.blue, size: 28),
                        const SizedBox(width: 12),
                        Text(
                          'Bus ${_activeRoute!['number']}',
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.my_location,
                            color: Colors.green, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text('${_activeRoute!['from']}')),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on,
                            color: Colors.red, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text('${_activeRoute!['to']}')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Your location is visible to all passengers',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.stop, color: Colors.white),
                label: const Text('Stop Sharing',
                    style:
                        TextStyle(fontSize: 18, color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Stop sharing?'),
                      content: const Text(
                          'Passengers will no longer see your live location.'),
                      actions: [
                        TextButton(
                            onPressed: () =>
                                Navigator.pop(ctx, false),
                            child: const Text('Cancel')),
                        ElevatedButton(
                          onPressed: () =>
                              Navigator.pop(ctx, true),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red),
                          child: const Text('Stop'),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await _stopSharing();
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteListUI() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _searchCtrl,
            decoration: const InputDecoration(
              hintText: 'Search by bus number, source or destination',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: _filter,
          ),
          const SizedBox(height: 8),
          Text(
            'Tap a bus to start sharing your live location',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
          const SizedBox(height: 8),
          if (_loading)
            const Expanded(
                child: Center(child: CircularProgressIndicator())),
          if (_error != null)
            Expanded(child: Center(child: Text(_error!))),
          if (!_loading && _error == null)
            Expanded(
              child: _filtered.isEmpty
                  ? const Center(child: Text('No routes found'))
                  : ListView.separated(
                      itemCount: _filtered.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final r = _filtered[index];
                        return Card(
                          shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(12)),
                          child: ListTile(
                            leading: const Icon(
                                Icons.directions_bus,
                                color: Colors.blue),
                            title: Text('Bus ${r['number']}'),
                            subtitle: Text(
                                '${r['from']} → ${r['to']}'),
                            trailing: _startingTrip
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child:
                                        CircularProgressIndicator(
                                            strokeWidth: 2))
                                : const Icon(Icons.play_arrow,
                                    color: Colors.green),
                            onTap: _startingTrip
                                ? null
                                : () => _onRouteTapped(r),
                          ),
                        );
                      },
                    ),
            ),
        ],
      ),
    );
  }
}
