import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../services/api_service.dart';
import '../services/geojson_service.dart';
import '../utils/error_handler.dart';
import 'live_map_screen.dart';

class RoutePlannerScreen extends StatefulWidget {
  const RoutePlannerScreen({super.key});

  @override
  State<RoutePlannerScreen> createState() => _RoutePlannerScreenState();
}

class _RoutePlannerScreenState extends State<RoutePlannerScreen> {
  final _fromController = TextEditingController();
  final _toController = TextEditingController();
  LatLng? _fromLatLng;
  LatLng? _toLatLng;
  bool _loadingFrom = false;
  bool _loadingTo = false;
  bool _findingRoute = false;
  List<Map<String, dynamic>> _fromSuggestions = [];
  List<Map<String, dynamic>> _toSuggestions = [];
  List<Map<String, dynamic>> _osmStops = [];

  @override
  void initState() {
    super.initState();
    _loadStops();
  }

  Future<List<LatLng>?> _fetchOsrmRoute(LatLng src, LatLng dst) async {
    try {
      final srcLon = src.longitude;
      final srcLat = src.latitude;
      final dstLon = dst.longitude;
      final dstLat = dst.latitude;
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/$srcLon,$srcLat;$dstLon,$dstLat?overview=full&geometries=geojson',
      );
      final resp = await http.get(url).timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        if ((data['code'] as String?)?.toLowerCase() == 'ok' &&
            (data['routes'] as List).isNotEmpty) {
          final route = (data['routes'] as List).first as Map<String, dynamic>;
          final geometry = route['geometry'] as Map<String, dynamic>?;
          final coords = (geometry?['coordinates'] as List<dynamic>?) ?? [];
          final List<LatLng> routeCoords = coords
              .map<LatLng>(
                (c) =>
                    LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
              )
              .toList();
          debugPrint('OSRM route points: ${routeCoords.length}');
          return routeCoords;
        }
      }
    } catch (e) {
      debugPrint('OSRM fetch failed: $e');
    }
    return null;
  }

  Future<void> _loadStops() async {
    await GeoJsonService.loadRoutes();
    final res = await GeoJsonService.loadStops();
    setState(() {
      _osmStops = res.stops
          .map(
            (s) => {
              'description': s['name'],
              'lat': (s['pos'] as LatLng).latitude,
              'lng': (s['pos'] as LatLng).longitude,
              'type': 'stop',
            },
          )
          .toList();
    });
  }

  Future<void> _searchPlaces(String query, bool isFrom) async {
    if (query.trim().isEmpty) {
      setState(() {
        if (isFrom) {
          _fromSuggestions = [];
        } else {
          _toSuggestions = [];
        }
      });
      return;
    }
    setState(() {
      if (isFrom) {
        _loadingFrom = true;
      } else {
        _loadingTo = true;
      }
    });
    try {
      final res = await ApiService().autocomplete(query);
      final preds = (res['predictions'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(
            (p) => {
              'description': p['description'],
              'place_id': p['place_id'],
              'type': 'place',
            },
          )
          .toList();
      final combined = [
        ...preds,
        ..._osmStops.where(
          (s) => (s['description'] as String).toLowerCase().contains(
            query.toLowerCase(),
          ),
        ),
      ];
      setState(() {
        if (isFrom) {
          _fromSuggestions = combined;
        } else {
          _toSuggestions = combined;
        }
      });
    } catch (e) {
      ErrorHandler.handleError(context, e);
    } finally {
      setState(() {
        if (isFrom) {
          _loadingFrom = false;
        } else {
          _loadingTo = false;
        }
      });
    }
  }

  Future<void> _selectSuggestion(Map<String, dynamic> item, bool isFrom) async {
    try {
      if ((item['type'] as String?) == 'place') {
        final detail = await ApiService().getPlaceDetails(
          item['place_id'] as String,
        );
        final result = detail['result'] as Map<String, dynamic>?;
        final loc = result?['geometry']?['location'] as Map<String, dynamic>?;
        final lat = (loc?['lat'] as num?)?.toDouble();
        final lng = (loc?['lng'] as num?)?.toDouble();
        if (lat != null && lng != null) {
          _assignLocation(
            LatLng(lat, lng),
            item['description'] as String? ?? '',
            isFrom,
          );
        }
      } else {
        final lat = item['lat'] as double;
        final lng = item['lng'] as double;
        _assignLocation(
          LatLng(lat, lng),
          item['description'] as String? ?? '',
          isFrom,
        );
      }
    } catch (e) {
      ErrorHandler.handleError(context, e);
    }
  }

  void _assignLocation(LatLng pos, String label, bool isFrom) {
    setState(() {
      if (isFrom) {
        _fromLatLng = pos;
        _fromController.text = label;
      } else {
        _toLatLng = pos;
        _toController.text = label;
      }
      if (isFrom) {
        _fromSuggestions = [];
      } else {
        _toSuggestions = [];
      }
    });
  }

  void _findRoutes() {
    if (_fromLatLng == null || _toLatLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select both start and destination')),
      );
      return;
    }
    // Fetch route from OSRM, show loading state
    setState(() => _findingRoute = true);
    _fetchOsrmRoute(_fromLatLng!, _toLatLng!).then((routeCoords) {
      setState(() => _findingRoute = false);
      if (routeCoords == null) {
        // inform user and fall back to straight line
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Road route not found — showing straight line fallback',
            ),
          ),
        );
      }
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LiveMapScreen(
            startPoint: _fromLatLng,
            endPoint: _toLatLng,
            stopName: '${_fromController.text} → ${_toController.text}',
            routeCoords: routeCoords,
          ),
        ),
      );
    });
    // ensure _findingRoute reset in case of unexpected synchronous errors
    Future.delayed(const Duration(seconds: 10), () {
      if (mounted && _findingRoute) setState(() => _findingRoute = false);
    });
  }

  @override
  void dispose() {
    _fromController.dispose();
    _toController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trip Planner')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _locationField(
                    label: 'From',
                    controller: _fromController,
                    isFrom: true,
                    loading: _loadingFrom,
                    suggestions: _fromSuggestions,
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.blue.shade50,
                      child: const Icon(Icons.swap_vert, color: Colors.blue),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _locationField(
                    label: 'To',
                    controller: _toController,
                    isFrom: false,
                    loading: _loadingTo,
                    suggestions: _toSuggestions,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _findingRoute ? null : _findRoutes,
                      icon: const Icon(Icons.alt_route),
                      label: _findingRoute
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Find Route'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _locationField({
    required String label,
    required TextEditingController controller,
    required bool isFrom,
    required bool loading,
    required List<Map<String, dynamic>> suggestions,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'Enter $label location',
            prefixIcon: Icon(
              isFrom ? Icons.location_on_outlined : Icons.flag_outlined,
            ),
            border: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
          onChanged: (v) => _searchPlaces(v, isFrom),
        ),
        if (loading) const LinearProgressIndicator(minHeight: 2),
        ...suggestions.map(
          (s) => ListTile(
            title: Text(s['description'] as String? ?? ''),
            onTap: () => _selectSuggestion(s, isFrom),
          ),
        ),
      ],
    );
  }
}
