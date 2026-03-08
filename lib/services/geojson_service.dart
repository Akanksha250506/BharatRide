import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter/material.dart';

class GeoStopsResult {
  GeoStopsResult({required this.stops});
  final List<Map<String, dynamic>> stops;
}

// Top-level parser for compute (must be a top-level function)
List<List<List<double>>> _parseRoutes(String raw) {
  final Map<String, dynamic> jsonData =
      json.decode(raw) as Map<String, dynamic>;
  final features = (jsonData['features'] as List<dynamic>? ?? []);
  final List<List<List<double>>> polylines = [];

  for (final feature in features) {
    final geom =
        (feature as Map<String, dynamic>)['geometry'] as Map<String, dynamic>?;
    if (geom == null) continue;
    if (geom['type'] != 'MultiLineString' && geom['type'] != 'LineString') {
      continue;
    }

    final List<List<double>> polylinePoints = [];

    if (geom['type'] == 'LineString') {
      final coords = geom['coordinates'] as List<dynamic>?;
      if (coords != null) {
        for (final coord in coords) {
          if (coord is List && coord.length >= 2) {
            final lat = (coord[1] as num).toDouble();
            final lon = (coord[0] as num).toDouble();
            polylinePoints.add([lat, lon]);
          }
        }
      }
    }

    if (geom['type'] == 'MultiLineString') {
      final multi =
          geom['coordinates'] as List<dynamic>?; // List<List<List<num>>>
      if (multi != null) {
        for (final segment in multi) {
          final coords = segment as List<dynamic>;
          for (final coord in coords) {
            if (coord is List && coord.length >= 2) {
              final lat = (coord[1] as num).toDouble();
              final lon = (coord[0] as num).toDouble();
              polylinePoints.add([lat, lon]);
            }
          }
        }
      }
    }

    if (polylinePoints.isNotEmpty) {
      polylines.add(polylinePoints);
    }
  }

  return polylines;
}

List<Map<String, dynamic>> _parseStops(String raw) {
  final Map<String, dynamic> jsonData =
      json.decode(raw) as Map<String, dynamic>;
  final features = (jsonData['features'] as List<dynamic>? ?? []);
  final List<Map<String, dynamic>> stops = [];

  for (final feature in features) {
    final f = feature as Map<String, dynamic>;
    final geom = f['geometry'] as Map<String, dynamic>?;
    if (geom == null || geom['type'] != 'Point') continue;
    final coords = geom['coordinates'] as List<dynamic>?;
    if (coords == null || coords.length < 2) continue;

    final lat = (coords[1] as num).toDouble();
    final lng = (coords[0] as num).toDouble();
    final props = f['properties'] as Map<String, dynamic>?;
    final stopName =
        (props?['name'] ?? props?['stop_name'] ?? 'Stop') as String;

    stops.add({'name': stopName, 'lat': lat, 'lng': lng});
  }

  return stops;
}

List<Map<String, String>> _parseBusRoutes(String raw) {
  final data = json.decode(raw) as List<dynamic>;
  final List<Map<String, String>> out = [];
  for (final item in data.whereType<Map<String, dynamic>>()) {
    final num = (item['BUS NUMBER'] ?? '').toString();
    final from = (item['FROM (source)'] ?? '').toString();
    final to = (item['TO (destination)'] ?? '').toString();
    if (num.isNotEmpty) {
      out.add({
        'BUS NUMBER': num,
        'FROM (source)': from,
        'TO (destination)': to,
      });
    }
  }
  return out;
}

// Fallback: try to recover concatenated or slightly malformed JSON by extracting balanced `{...}` objects
List<Map<String, String>> _recoverBusRoutesFromRaw(String raw) {
  final List<Map<String, String>> out = [];
  try {
    final buffer = StringBuffer();
    int depth = 0;
    int start = -1;
    for (int i = 0; i < raw.length; i++) {
      final ch = raw[i];
      if (ch == '{') {
        if (depth == 0) start = i;
        depth++;
      }
      if (ch == '}') {
        depth--;
        if (depth == 0 && start != -1) {
          final objStr = raw.substring(start, i + 1);
          try {
            final decoded = json.decode(objStr) as Map<String, dynamic>;
            final num = (decoded['BUS NUMBER'] ?? decoded['bus_number'] ?? '').toString();
            final from = (decoded['FROM (source)'] ?? decoded['from'] ?? '').toString();
            final to = (decoded['TO (destination)'] ?? decoded['to'] ?? '').toString();
            if (num.isNotEmpty) {
              out.add({
                'BUS NUMBER': num,
                'FROM (source)': from,
                'TO (destination)': to,
              });
            }
          } catch (_) {
            // ignore malformed object
          }
          start = -1;
        }
      }
    }
  } catch (e) {
    debugPrint('recoverBusRoutesFromRaw failed: $e');
  }
  return out;
}

class GeoJsonService {
  /// Loads OSM bus route polylines from GeoJSON.
  static Future<List<Polyline>> loadRoutes({
    String path = 'assets/osm/bus_routes.geojson',
  }) async {
    try {
      final raw = await rootBundle.loadString(path);
      final parsed = await compute(_parseRoutes, raw);
      final List<Polyline> polylines = [];
      for (final poly in parsed) {
        final List<LatLng> polylinePoints = [];
        for (final pt in poly) {
          final lat = (pt[0] as num).toDouble();
          final lon = (pt[1] as num).toDouble();
          polylinePoints.add(LatLng(lat, lon));
        }
        if (polylinePoints.isNotEmpty) {
          polylines.add(
            Polyline(
              points: polylinePoints,
              color: Colors.blue,
              strokeWidth: 4,
            ),
          );
        }
      }
      return polylines;
    } catch (e) {
      debugPrint('GeoJsonService.loadRoutes error: $e');
      return [];
    }
  }

  /// Loads OSM bus stops from GeoJSON.
  static Future<GeoStopsResult> loadStops({
    String path = 'assets/osm/bus_stops.geojson',
  }) async {
    try {
      final raw = await rootBundle.loadString(path);
      final parsedStops = await compute(_parseStops, raw);
      // Each stop: {name, lat, lng}
      final stops = parsedStops
          .map(
            (s) => {
              'name': s['name'],
              'pos': LatLng(s['lat'], s['lng']),
              'lat': s['lat'],
              'lng': s['lng'],
            },
          )
          .toList();
      return GeoStopsResult(stops: stops);
    } catch (e) {
      debugPrint('GeoJsonService.loadStops error: $e');
      return GeoStopsResult(stops: []);
    }
  }

  /// Loads all OSM bus stops from GeoJSON as a list.
  static Future<List<Map<String, dynamic>>> loadAllStops({
    String path = 'assets/osm/bus_stops.geojson',
  }) async {
    try {
      final raw = await rootBundle.loadString(path);
      final parsedStops = await compute(_parseStops, raw);
      // Each stop: {name, lat, lng}
      return parsedStops
          .map(
            (s) => {
              'name': s['name'],
              'pos': LatLng(s['lat'], s['lng']),
              'lat': s['lat'],
              'lng': s['lng'],
            },
          )
          .toList();
    } catch (e) {
      debugPrint('GeoJsonService.loadAllStops error: $e');
      return [];
    }
  }

  GeoJsonService._();
  // static List _routePoints = [];
  static List<Map<String, String>>? _cachedBusRoutes;

  // loadRoutes now offloads JSON parsing to a background isolate via compute

  // loadStops offloads JSON parsing to compute, then filters stops on main isolate
  // Removed Google Maps code from loadStops

  // Load bus routes JSON using compute and cache result
  static Future<List<Map<String, String>>> loadBusRoutes({
    String path = 'assets/osm/334186982-BEST-Bus-Route_yourgpt.json',
  }) async {
    try {
      if (_cachedBusRoutes != null) return _cachedBusRoutes!;
      // prefer a cleaned fixed file if present
      final fixedPath = 'assets/osm/334186982-BEST-Bus-Route_yourgpt.fixed.json';
      final usePath = await (() async {
        try {
          await rootBundle.loadString(fixedPath);
          return fixedPath;
        } catch (_) {
          return path;
        }
      })();
      final raw = await rootBundle.loadString(usePath);
      try {
        // try normal json decode via compute
        final parsed = await compute(_parseBusRoutes, raw);
        _cachedBusRoutes = parsed;
        debugPrint('Bus routes loaded: ${_cachedBusRoutes!.length}');
        return _cachedBusRoutes!;
      } catch (e) {
        debugPrint('Primary parse failed, attempting recovery: $e');
        // attempt to recover individual objects
        final recovered = _recoverBusRoutesFromRaw(raw);
        _cachedBusRoutes = recovered;
        debugPrint('Recovered bus routes: ${_cachedBusRoutes!.length}');
        return _cachedBusRoutes!;
      }
    } catch (e) {
      debugPrint('GeoJsonService.loadBusRoutes error: $e');
      _cachedBusRoutes = [];
      return [];
    }
  }

  // Load all stops without filtering by route points. Returns list of {'name': String, 'pos': LatLng}
  // Removed Google Maps code from loadAllStops

  static void clearBusRoutesCache() {
    _cachedBusRoutes = null;
  }

  // Removed Google Maps code from fetchStopsFromOverpass

  /// Returns stops for a specific bus number using route_ref field.
  static Future<List<Map<String, dynamic>>> filterStopsByBusNumber(
    String busNumber, {
    String path = 'assets/osm/bus_stops.geojson',
  }) async {
    try {
      final raw = await rootBundle.loadString(path);
      final Map<String, dynamic> jsonData =
          json.decode(raw) as Map<String, dynamic>;
      final features = (jsonData['features'] as List<dynamic>? ?? []);
      final List<Map<String, dynamic>> filteredStops = [];
      // Improved normalization: remove all non-alphanum, lowercase, and ignore spaces
      String normalize(String s) =>
          s.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
      final normalizedBus = normalize(busNumber);
      for (final feature in features) {
        final f = feature as Map<String, dynamic>;
        final props = f['properties'] as Map<String, dynamic>?;
        final geom = f['geometry'] as Map<String, dynamic>?;
        if (props == null || geom == null || geom['type'] != 'Point') continue;
        final routeRef = props['route_ref'] as String?;
        if (routeRef == null) continue;
        // Split route_ref by comma or semicolon, trim spaces, remove trailing commas
        final routeNumbers = routeRef
            .split(RegExp(r'[;,]'))
            .map((s) => normalize(s))
            .where((s) => s.isNotEmpty)
            .toList();
        // Normalize bus number for comparison
        final matches = routeNumbers.any((r) => r == normalizedBus);
        if (!matches) continue;
        final coords = geom['coordinates'] as List<dynamic>?;
        if (coords == null || coords.length < 2) continue;
        final lat = (coords[1] as num).toDouble();
        final lng = (coords[0] as num).toDouble();
        final stopName =
            (props['name'] ?? props['stop_name'] ?? 'Stop') as String;
        filteredStops.add({'name': stopName, 'lat': lat, 'lng': lng});
      }
      debugPrint(
        'Filtered stops for bus $busNumber: count=${filteredStops.length}, normalized=$normalizedBus',
      );
      return filteredStops;
    } catch (e) {
      debugPrint('filterStopsByBusNumber error: $e');
      return [];
    }
  }

  // Removed Google Maps LatLng parsing

  // Removed Google Maps Polyline parsing

  // Removed Google Maps Marker parsing

  // Removed Google Maps loadAllStopsGoogle

  // Removed Google Maps filterStopsByBusNumberGoogle

  // Removed Google Maps fetchStopsFromOverpassGoogle
}
