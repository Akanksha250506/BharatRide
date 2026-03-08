import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/api_service.dart';
import '../services/geojson_service.dart';
import '../services/local_storage.dart';
import 'live_map_screen.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class SearchResultScreen extends StatefulWidget {
  const SearchResultScreen({
    super.key,
    this.selectedLocation,
    this.query,
    this.mode,
  });
  final LatLng? selectedLocation;
  final String? query;
  final String? mode;

  @override
  State<SearchResultScreen> createState() => _SearchResultScreenState();
}

class _SearchResultScreenState extends State<SearchResultScreen> {
  final List<Map<String, dynamic>> _stops = [];
  Map<String, String>? _busRoute;
  bool _loading = true;
  bool _loadingRoute = false;
  bool _busNotFound = false;
  static List<Map<String, dynamic>>? _busData;

  @override
  void initState() {
    super.initState();
    _loadBusRouteIfAny();
  }

  Future<void> _loadBusRouteIfAny() async {
    try {
      final query = widget.query?.trim();
      final mode = widget.mode ?? '';
      if (mode == 'busNumber' && query != null && query.isNotEmpty) {
        final bus = await _findBusRoute(query);
        if (bus != null) {
          if (!mounted) return;
          setState(() {
            _busRoute = bus;
            _loading = false;
          });
          return;
        } else {
          if (!mounted) return;
          setState(() {
            _busNotFound = true;
            _loading = false;
          });
          return;
        }
      }
      await _loadStops();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Search failed: ${e.toString()}')));
    }
  }

  String _norm(String input) =>
      input.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  List<String> _tokens(String input) => _norm(
    input,
  ).split(RegExp(r'[^a-z0-9]')).where((e) => e.isNotEmpty).toList();

  Future<Map<String, String>?> _findBusRoute(String query) async {
    try {
      // Load bus routes using GeoJsonService which has a robust recovery for malformed JSON
      final rawList = await GeoJsonService.loadBusRoutes();
      final list = rawList
          .map((m) => m.map((k, v) => MapEntry(k, v)))
          .toList();
       final normalized = _norm(query);
       if (normalized.isEmpty) return null;
       Map<String, String>? exact;
       for (final map in list) {
         final numRaw = map['BUS NUMBER'] ?? '';
         final tokens = _tokens(numRaw);
         final hasExact = tokens.any((t) => t == normalized || normalized == t);
         final hasPrefix = tokens.any(
           (t) => t.startsWith(normalized) || normalized.startsWith(t),
         );
         if (hasExact || hasPrefix) {
           final candidate = {
             'number': numRaw.isNotEmpty ? numRaw : query,
             'from': map['FROM (source)'] ?? '',
             'to': map['TO (destination)'] ?? '',
           };
           if (hasExact) return candidate;
           exact ??= candidate;
         }
       }
       return exact;
     } catch (e) {
       debugPrint('findBusRoute error: $e');
     }
     return null;
   }

  Future<void> _loadStops() async {
    try {
      await GeoJsonService.loadRoutes();
      final res = await GeoJsonService.loadStops();
      final loc = widget.selectedLocation;
      final mode = widget.mode ?? '';
      final query = widget.query?.toLowerCase();
      final items = res.stops
          .map((s) {
            final LatLng pos = s['pos'] as LatLng;
            final double? dist = loc != null
                ? _distanceInMeters(loc, pos)
                : null;
            return {
              'name': s['name'] as String? ?? 'Stop',
              'pos': pos,
              'distance': dist,
            };
          })
          .where((m) {
            if (mode == 'stopName' && query != null && query.isNotEmpty) {
              return (m['name'] as String).toLowerCase().contains(query);
            }
            return true;
          })
          .toList();
      if (loc != null && mode != 'stopName') {
        items.sort(
          (a, b) => (a['distance'] as double? ?? double.infinity).compareTo(
            b['distance'] as double? ?? double.infinity,
          ),
        );
      }
      if (!mounted) return;
      setState(() {
        _stops
          ..clear()
          ..addAll(items);
        _loading = false;
      });
    } catch (e) {
      debugPrint('loadStops error: $e');
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load stops: ${e.toString()}')),
      );
    }
  }

  double _distanceInMeters(LatLng a, LatLng b) {
    const earthRadius = 6371000.0;
    final dLat = (b.latitude - a.latitude) * (math.pi / 180.0);
    final dLng = (b.longitude - a.longitude) * (math.pi / 180.0);
    final lat1 = a.latitude * (math.pi / 180.0);
    final lat2 = b.latitude * (math.pi / 180.0);
    final hav =
        (1 - math.cos(dLat / 2)) / 2 +
        math.cos(lat1) * math.cos(lat2) * (1 - math.cos(dLng / 2)) / 2;
    return earthRadius * 2 * math.asin(math.sqrt(hav));
  }

  Future<LatLng?> _geocodePlace(String name) async {
    final res = await ApiService().autocomplete(name);
    final preds = (res['predictions'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
    if (preds.isEmpty) return null;
    final first = preds.first;
    final detail = await ApiService().getPlaceDetails(
      first['place_id'] as String,
    );
    final result = detail['result'] as Map<String, dynamic>?;
    final loc = result?['geometry']?['location'] as Map<String, dynamic>?;
    final lat = (loc?['lat'] as num?)?.toDouble();
    final lng = (loc?['lng'] as num?)?.toDouble();
    if (lat == null || lng == null) return null;
    return LatLng(lat, lng);
  }

  Future<void> _openBusOnMap() async {
    if (_busRoute == null) return;
    setState(() => _loadingRoute = true);
    try {
      final from = await _geocodePlace(_busRoute!['from']!);
      final to = await _geocodePlace(_busRoute!['to']!);
      if (from == null || to == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not find coordinates for this route'),
          ),
        );
        return;
      }

      // Fetch route from OSRM
      List<LatLng>? routeCoords;
      try {
        final srcLon = from.longitude;
        final srcLat = from.latitude;
        final dstLon = to.longitude;
        final dstLat = to.latitude;
        final osrmUrl = Uri.parse(
          'https://router.project-osrm.org/route/v1/driving/$srcLon,$srcLat;$dstLon,$dstLat?overview=full&geometries=geojson',
        );
        final resp = await http
            .get(osrmUrl)
            .timeout(const Duration(seconds: 8));
        if (resp.statusCode == 200) {
          final data = jsonDecode(resp.body) as Map<String, dynamic>;
          if ((data['code'] as String?) == 'Ok' &&
              (data['routes'] as List).isNotEmpty) {
            final route =
                (data['routes'] as List).first as Map<String, dynamic>;
            final geometry = route['geometry'] as Map<String, dynamic>?;
            final coords = (geometry?['coordinates'] as List<dynamic>?) ?? [];
            routeCoords = coords
                .map<LatLng>(
                  (c) => LatLng(
                    (c[1] as num).toDouble(),
                    (c[0] as num).toDouble(),
                  ),
                )
                .toList();
          }
        }
      } catch (e) {
        debugPrint('OSRM route fetch failed: $e');
        routeCoords = null;
      }

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LiveMapScreen(
            startPoint: from,
            endPoint: to,
            stopName: _busRoute!['number'], // Pass only bus number
            busDocId: _busRoute!['number']?.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), ''),
            routeCoords: routeCoords,
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Route lookup failed: ${e.toString()}')),
      );
    } finally {
      if (mounted) setState(() => _loadingRoute = false);
    }
  }

  Future<void> _saveBusRoute() async {
    if (_busRoute == null) return;
    await LocalStorage.saveRoute({
      'number': _busRoute!['number'] ?? '',
      'name': '${_busRoute!['from'] ?? ''} → ${_busRoute!['to'] ?? ''}',
      'from': _busRoute!['from'] ?? '',
      'to': _busRoute!['to'] ?? '',
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved route ${_busRoute!['number'] ?? ''}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_busNotFound) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.query ?? 'Bus')),
        body: const Center(child: Text('No bus found for this number.')),
      );
    }

    if (_busRoute != null) {
      return Scaffold(
        appBar: AppBar(title: Text('Bus ${_busRoute!['number']}')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bus ${_busRoute!['number']}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('From: ${_busRoute!['from']}'),
                  Text('To: ${_busRoute!['to']}'),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      FilledButton(
                        onPressed: _loadingRoute ? null : _openBusOnMap,
                        child: _loadingRoute
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Show Route'),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: _saveBusRoute,
                        icon: const Icon(Icons.bookmark_add_outlined),
                        label: const Text('Save Route'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.query ?? 'Search Results')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView.separated(
          itemCount: _stops.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final stop = _stops[index];
            final distanceMeters = stop['distance'] as double?;
            final distanceText = distanceMeters != null
                ? '${(distanceMeters / 1000).toStringAsFixed(distanceMeters > 1000 ? 1 : 2)} km away'
                : 'Stop';
            return Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                leading: const Icon(Icons.place_outlined),
                title: Text(stop['name'] as String),
                subtitle: Text(distanceText),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LiveMapScreen(
                        focusStop: stop['pos'] as LatLng,
                        stopName: stop['name'] as String,
                      ),
                    ),
                  );
                },
                trailing: FilledButton.tonal(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LiveMapScreen(
                          focusStop: stop['pos'] as LatLng,
                          stopName: stop['name'] as String,
                        ),
                      ),
                    );
                  },
                  child: const Text('Track Live Bus'),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
