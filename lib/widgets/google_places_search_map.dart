import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
// import 'package:latlong2/latlong.dart';

class GooglePlacesSearchMap extends StatefulWidget {
  // Removed Google Maps LatLng reference
  const GooglePlacesSearchMap({super.key});

  @override
  State<GooglePlacesSearchMap> createState() => _GooglePlacesSearchMapState();
}

class _GooglePlacesSearchMapState extends State<GooglePlacesSearchMap> {
  final TextEditingController _searchController = TextEditingController();
  final MapController _mapController = MapController();
  Timer? _debounce;
  List<Map<String, dynamic>> _suggestions = [];
  bool _loading = false;
  String? _error;
  static const String _apiKey = 'AIzaSyCSoeBp3XSAoI-0PFdVQ8CbVJKdHGOUd_8';

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (value.trim().isNotEmpty) {
        _fetchSuggestions(value.trim());
      } else {
        setState(() {
          _suggestions = [];
        });
      }
    });
  }

  Future<void> _fetchSuggestions(String input) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/autocomplete/json?input=${Uri.encodeComponent(input)}&key=$_apiKey&components=country:in',
    );
    try {
      final response = await http.get(url);
      debugPrint('Autocomplete response: ${response.body}');
      final data = jsonDecode(response.body);
      if (data['status'] == 'OK') {
        setState(() {
          _suggestions = List<Map<String, dynamic>>.from(data['predictions']);
        });
      } else {
        setState(() {
          _suggestions = [];
          _error = data['error_message'] ?? data['status'];
        });
      }
    } catch (e) {
      setState(() {
        _suggestions = [];
        _error = 'Failed to fetch suggestions';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _onSuggestionTap(Map<String, dynamic> suggestion) async {
    final placeId = suggestion['place_id'];
    setState(() {
      _loading = true;
      _suggestions = [];
      _searchController.text = suggestion['description'] ?? '';
      // Removed Google Maps route and marker state
    });
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&key=$_apiKey',
    );
    try {
      final response = await http.get(url);
      debugPrint('Place details response: ${response.body}');
      final data = jsonDecode(response.body);
      if (data['status'] == 'OK') {
        // Removed Google Maps LatLng and map move logic
      } else {
        setState(() {
          _error = data['error_message'] ?? data['status'];
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to fetch place details';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  // Removed Google Maps route fetching logic

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: const Color.fromRGBO(0, 0, 0, 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search location',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        setState(() {
                          _searchController.clear();
                          _suggestions.clear();
                        });
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 16,
                horizontal: 16,
              ),
            ),
            onChanged: _onSearchChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestions() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: _suggestions.isEmpty
          ? const SizedBox.shrink()
          : Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: const Color.fromRGBO(0, 0, 0, 0.05),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _suggestions.length,
                itemBuilder: (context, index) {
                  final suggestion = _suggestions[index];
                  return ListTile(
                    title: Text(suggestion['description'] ?? ''),
                    onTap: () => _onSuggestionTap(suggestion),
                  );
                },
              ),
            ),
    );
  }

  Widget _buildRouteInfo() {
    // No route info to show since Google Maps code is removed
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Google Places Search Map')),
      body: Stack(
        children: [
          Column(
            children: [
              _buildSearchBar(),
              if (_loading) const LinearProgressIndicator(),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              _buildSuggestions(),
              _buildRouteInfo(),
              // Removed Google Maps FlutterMap and all map/marker/polyline layers
            ],
          ),
        ],
      ),
    );
  }
}

// Reminder: Add <uses-permission android="android.permission.INTERNET"/> to AndroidManifest.xml
