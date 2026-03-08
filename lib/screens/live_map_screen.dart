import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class LiveMapScreen extends StatefulWidget {
  const LiveMapScreen({
    super.key,
    this.focusStop,
    this.stopName,
    this.busDocId,
    this.startPoint,
    this.endPoint,
    this.routeCoords,
  });
  final LatLng? focusStop;
  final String? stopName;
  final String? busDocId;
  final LatLng? startPoint;
  final LatLng? endPoint;
  // routeCoords: list of LatLng that follows the road (from OSRM). If null, app falls back to straight line.
  final List<LatLng>? routeCoords;

  @override
  State<LiveMapScreen> createState() => _LiveMapScreenState();
}

class _LiveMapScreenState extends State<LiveMapScreen> with TickerProviderStateMixin {
  static const LatLng _fallbackCenter = LatLng(19.0760, 72.8777);
  final MapController _mapController = MapController();
  List<Marker> _markers = [];
  List<Polyline> _polylines = [];
  bool _loading = true;
  Map<String, dynamic>? _stopDetails;
  // driver live position (from Realtime DB or Firestore)
  LatLng? _driverPosition;
  StreamSubscription<DatabaseEvent>? _liveSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _fsSub;
  LatLng? _lastDriverPosition;
  bool _didPanToDriver = false; // pan to driver only once on first update
  // auto-follow driver on updates
  bool _autoFollow = true;
  // animation controller for pulsing marker
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();
    _loadData();
    _subscribeToLiveLocation();
  }

  @override
  void dispose() {
    _liveSub?.cancel();
    _fsSub?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _subscribeToLiveLocation() {
    // derive a document id from busDocId or stopName (bus number)
    String? busId = widget.busDocId;
    if (busId == null || busId.trim().isEmpty) {
      // allow passing bus number in stopName as fallback
      busId = widget.stopName;
    }
    if (busId == null || busId.trim().isEmpty) return;
    final docId = busId.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    debugPrint('LiveMap subscribing to live_locations/$docId');

    // Subscribe to Realtime Database path first
    try {
      final ref = FirebaseDatabase.instance.ref('live_locations/$docId');
      _liveSub = ref.onValue.listen((event) {
        if (!mounted) return;
        final val = event.snapshot.value;
        if (val == null) return;
        try {
          final map = (val is Map) ? Map<dynamic, dynamic>.from(val) : null;
          if (map == null) return;
          final rawLat = map['lat'];
          final rawLng = map['lng'];
          final lat = (rawLat is num) ? rawLat.toDouble() : double.tryParse(rawLat?.toString() ?? '');
          final lng = (rawLng is num) ? rawLng.toDouble() : double.tryParse(rawLng?.toString() ?? '');
          if (lat != null && lng != null) {
            _updateDriverPosition(LatLng(lat, lng));
          }
        } catch (e) {
          debugPrint('Error parsing realtime snapshot for $docId: $e');
        }
      }, onError: (e) {
        debugPrint('Live location subscription error (RTDB): $e');
      });
    } catch (e) {
      debugPrint('Failed to subscribe to realtime DB live location: $e');
    }

    // Also subscribe to Firestore as a fallback (some parts of app might write there)
    try {
      final fsRef = FirebaseFirestore.instance.collection('live_locations').doc(docId);
      _fsSub = fsRef.snapshots().listen((snapshot) {
        if (!mounted) return;
        if (!snapshot.exists) return;
        final data = snapshot.data();
        if (data == null) return;
        try {
          final rawLat = data['lat'];
          final rawLng = data['lng'];
          final lat = (rawLat is num) ? rawLat.toDouble() : double.tryParse(rawLat?.toString() ?? '');
          final lng = (rawLng is num) ? rawLng.toDouble() : double.tryParse(rawLng?.toString() ?? '');
          if (lat != null && lng != null) {
            _updateDriverPosition(LatLng(lat, lng));
          }
        } catch (e) {
          debugPrint('Error parsing Firestore snapshot for $docId: $e');
        }
      }, onError: (e) {
        debugPrint('Live location subscription error (Firestore): $e');
      });
    } catch (e) {
      debugPrint('Failed to subscribe to firestore live location: $e');
    }
  }

  void _updateDriverPosition(LatLng pos) {
    // centralize update logic so both RTDB and Firestore use the same code
    setState(() {
      _driverPosition = pos;
      // remove any existing driver marker by matching previous position
      if (_lastDriverPosition != null) {
        _markers.removeWhere((m) => m.point == _lastDriverPosition);
      }
      final driverMarker = Marker(
        point: _driverPosition!,
        width: 56,
        height: 56,
        // use pulsing marker widget to show movement
        child: PulsingMarker(controller: _pulseController, color: Colors.red, child: const Icon(Icons.directions_bus, color: Colors.white)),
      );
      _markers.add(driverMarker);
      _lastDriverPosition = _driverPosition;
      // If this is first driver update, pan/zoom to driver for user convenience
      if (_autoFollow) {
        try {
          _mapController.move(_driverPosition!, 14);
        } catch (e) {
          debugPrint('Failed to move map to driver position: $e');
        }
      } else if (!_didPanToDriver) {
        // pan once if auto-follow disabled (first discovery)
        try {
          _mapController.move(_driverPosition!, 14);
          _didPanToDriver = true;
        } catch (e) {
          debugPrint('Failed to move map to driver position: $e');
        }
      }
    });
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _stopDetails = null;
    });
    final focus = widget.focusStop;

    // Only show bus marker and selected stop marker (if any)
    List<Marker> markerList = [];
    if (focus != null) {
      markerList.add(
        Marker(
          point: focus,
          width: 40,
          height: 40,
          child: const Icon(Icons.location_on, color: Colors.green, size: 32),
        ),
      );
      // Fetch Google Places details for this stop
      await _fetchGooglePlaceDetails(focus);
    }

    // If a route was passed in (from OSRM) show it and start/end markers
    final List<Polyline> polylineList = [];
    if (widget.routeCoords != null && widget.routeCoords!.isNotEmpty) {
      // add polyline for the route
      polylineList.add(
        Polyline(
          points: widget.routeCoords!,
          color: Colors.blue,
          strokeWidth: 4.0,
        ),
      );

      // add start/end markers if provided
      if (widget.startPoint != null) {
        markerList.add(
          Marker(
            point: widget.startPoint!,
            width: 36,
            height: 36,
            child: const Icon(Icons.location_on, color: Colors.green),
          ),
        );
      }
      if (widget.endPoint != null) {
        markerList.add(
          Marker(
            point: widget.endPoint!,
            width: 36,
            height: 36,
            child: const Icon(Icons.flag, color: Colors.red),
          ),
        );
      }
    }

    // Do NOT add any other stop markers or route polylines here
    // Only show the live bus marker (added by the RTDB/Firestore stream)
    setState(() {
      _markers = markerList;
      _polylines = polylineList;
      // If driverPosition already present (subscription fired early), ensure it's added
      if (_driverPosition != null) {
        if (_lastDriverPosition != null) {
          _markers.removeWhere((m) => m.point == _lastDriverPosition);
        }
        final driverMarker = Marker(
          point: _driverPosition!,
          width: 56,
          height: 56,
          child: PulsingMarker(controller: _pulseController, color: Colors.red, child: const Icon(Icons.directions_bus, color: Colors.white)),
        );
        _markers.add(driverMarker);
        _lastDriverPosition = _driverPosition;
      }
      _loading = false;
    });
    // Center map on focus/driver/fallback
    LatLng? target = focus ?? _fallbackCenter;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        // if routeCoords present, center on midpoint for better framing
        final route = widget.routeCoords;
        final moveTarget = (route != null && route.isNotEmpty)
            ? route[(route.length / 2).floor()]
            : target;
        _mapController.move(moveTarget, 14);
      } catch (e) {
        debugPrint('MapController.move failed: $e');
      }
    });
  }

  Future<void> _fetchGooglePlaceDetails(LatLng stopLatLng) async {
    // Use Google Places API to get details for the stop
    // You must have a valid API key in your project
    const apiKey = 'AIzaSyCSoeBp3XSAoI-0PFdVQ8CbVJKdHGOUd_8';
    final lat = stopLatLng.latitude;
    final lng = stopLatLng.longitude;
    final url =
        'https://maps.googleapis.com/maps/api/place/nearbysearch/json?location=$lat,$lng&radius=50&key=$apiKey';
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['results'] != null && data['results'].isNotEmpty) {
          setState(() {
            _stopDetails = data['results'][0];
          });
        }
      }
    } catch (e) {
      debugPrint('Google Places API error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Live Bus Map${widget.stopName != null ? ' - ${widget.stopName}' : ''}',
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: widget.focusStop ?? _fallbackCenter,
                    initialZoom: 13,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://{s}.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
                      subdomains: const ['a', 'b', 'c'],
                      userAgentPackageName: 'com.bharatride.app',
                    ),
                    if (_polylines.isNotEmpty)
                      PolylineLayer(
                        polylines: _polylines,
                      ),
                    MarkerLayer(markers: _markers),
                  ],
                ),
                // Floating controls: auto-follow toggle and center-on-driver
                Positioned(
                  right: 12,
                  bottom: 140,
                  child: Column(
                    children: [
                      FloatingActionButton.small(
                        heroTag: 'fab_autofollow',
                        onPressed: () {
                          setState(() {
                            _autoFollow = !_autoFollow;
                            if (_autoFollow && _driverPosition != null) {
                              try {
                                _mapController.move(_driverPosition!, 14);
                              } catch (e) {
                                debugPrint('Failed center on driver: $e');
                              }
                            }
                          });
                        },
                        tooltip: 'Toggle auto-follow',
                        child: Icon(_autoFollow ? Icons.lock_person : Icons.lock_open),
                      ),
                      const SizedBox(height: 8),
                      FloatingActionButton.small(
                        heroTag: 'fab_center',
                        onPressed: () {
                          if (_driverPosition != null) {
                            try {
                              _mapController.move(_driverPosition!, 14);
                            } catch (e) {
                              debugPrint('Failed center on driver: $e');
                            }
                          }
                        },
                        tooltip: 'Center on driver',
                        child: const Icon(Icons.my_location),
                      ),
                    ],
                  ),
                ),
                if (_stopDetails != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Card(
                      margin: const EdgeInsets.all(16),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _stopDetails!['name'] ?? _stopDetails!['vicinity'] ?? 'Stop',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            if (_stopDetails!['vicinity'] != null)
                              Text(_stopDetails!['vicinity']),
                            if (_stopDetails!['types'] != null)
                              Text('Types: \\${(_stopDetails!['types'] as List).join(", ")}'),
                          ],
                        ),
                      ),
                    ),
                  ),
                // Debug overlay (top-right)
                if (_driverPosition != null)
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Card(
                      color: Colors.white70,
                      elevation: 4,
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Driver Position', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text('lat: ${_driverPosition!.latitude.toStringAsFixed(5)}, lng: ${_driverPosition!.longitude.toStringAsFixed(5)}', style: const TextStyle(fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

// PulsingMarker widget: scales and draws a circular halo behind the child
class PulsingMarker extends StatelessWidget {
  const PulsingMarker({super.key, required this.controller, required this.child, this.color = Colors.red});
  final AnimationController controller;
  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // We'll use `withAlpha` to create translucent variants; avoids deprecated component accessors.

    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // animated halo
          AnimatedBuilder(
            animation: controller,
            builder: (context, _) {
              final value = (1.0 + controller.value * 0.6);
              final opacity = (1.0 - controller.value).clamp(0.0, 1.0);
              final int alpha = (0.35 * opacity * 255).clamp(0, 255).round();
              return Container(
                width: 40 * value,
                height: 40 * value,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withAlpha(alpha),
                ),
              );
            },
          ),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: [BoxShadow(color: color.withAlpha((0.4 * 255).round()), blurRadius: 4, spreadRadius: 1)],
            ),
            child: Center(child: child),
          ),
        ],
      ),
    );
  }
}

extension FirstWhereOrNullExtension<E> on Iterable<E> {
  E? firstWhereOrNull(bool Function(E) test) {
    for (final element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}
