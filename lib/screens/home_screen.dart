import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'profile_screen.dart';
import 'live_map_screen.dart';
import 'sos_screen.dart';
import 'search_result_screen.dart';
import 'route_planner_screen.dart';
import '../services/api_service.dart';
import '../services/local_storage.dart';
import '../utils/error_handler.dart';

enum SearchMode { busNumber, stopName, location }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  SearchMode _mode = SearchMode.busNumber;
  String _selectedCity = 'Mumbai';
  final List<Map<String, dynamic>> _alerts = [];
  final List<Map<String, dynamic>> _suggestions = [];
  bool _isSearching = false;
  int _notificationCount = 0;

  IconData? get _searchIcon => null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadNotificationCount();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadNotificationCount() async {
    final notifications = await LocalStorage.getEmergencyNotifications();
    final filtered = notifications.where((item) {
      final title = item['title']?.toLowerCase() ?? '';
      final message = item['message']?.toLowerCase() ?? '';
      return !(title.contains('demo') || message.contains('demo'));
    }).toList();
    setState(() {
      _notificationCount = filtered.length;
    });
  }

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ProfileScreen()),
    );
  }

  void _openLiveMap() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const LiveMapScreen()),
    );
  }

  void _openSearchResults() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SearchResultScreen(
          query: _searchController.text.isNotEmpty ? _searchController.text : null,
          mode: _mode.name,
        ),
      ),
    );
  }

  void _openSos() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SosScreen()),
    );
  }

  void _openSavedRoutes() {
    Navigator.pushNamed(context, '/saved-routes');
  }

  Future<void> _selectLocation() async {
    final locations = <String>['Mumbai', 'Delhi', 'Bengaluru', 'Hyderabad'];

    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 12),
          itemBuilder: (context, index) {
            final city = locations[index];
            final isSelected = city == _selectedCity;
            return ListTile(
              leading: const Icon(Icons.location_city_outlined),
              title: Text(city),
              trailing:
                  isSelected ? const Icon(Icons.check, color: Colors.blue) : null,
              onTap: () => Navigator.pop(context, city),
            );
          },
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemCount: locations.length,
        );
      },
    );

    if (choice != null && choice != _selectedCity) {
      setState(() {
        _selectedCity = choice;
      });
    }
  }

  Future<void> _search(String query) async {
    if (query.trim().isEmpty) return;
    // In bus number mode we do not call remote autocomplete; we just pass the query to results.
    if (_mode == SearchMode.busNumber) {
      setState(() {
        _suggestions.clear();
        _isSearching = false;
      });
      return;
    }
    setState(() {
      _isSearching = true;
      _suggestions.clear();
    });
    try {
      final res = await ApiService().autocomplete(query);
      final preds = (res['predictions'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();
      setState(() {
        _suggestions
          ..clear()
          ..addAll(preds);
      });
    } catch (e) {
      ErrorHandler.handleError(context, e);
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _selectSuggestion(Map<String, dynamic> item) async {
    final placeId = item['place_id'] as String?;
    if (placeId == null) return;
    try {
      final detail = await ApiService().getPlaceDetails(placeId);
      final result = detail['result'] as Map<String, dynamic>?;
      final loc = result?['geometry']?['location'] as Map<String, dynamic>?;
      final lat = (loc?['lat'] as num?)?.toDouble();
      final lng = (loc?['lng'] as num?)?.toDouble();
      final title = result?['name'] as String? ?? item['description'] as String?;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SearchResultScreen(
            selectedLocation: (lat != null && lng != null) ? LatLng(lat, lng) : null,
            query: title,
            mode: _mode.name,
          ),
        ),
      );
    } catch (e) {
      ErrorHandler.handleError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text('BharatRide'),
        centerTitle: true,
        actions: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                tooltip: 'Notifications',
                onPressed: () {
                  Navigator.pushNamed(context, '/notifications');
                  _loadNotificationCount(); // Refresh count after viewing
                },
              ),
              if (_notificationCount > 0)
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    height: 16,
                    width: 16,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$_notificationCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profile',
            onPressed: _openProfile,
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: _selectLocation,
                      icon: const Icon(Icons.location_on_outlined),
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_selectedCity),
                          const SizedBox(width: 6),
                          const Icon(Icons.expand_more, size: 18),
                        ],
                      ),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_alerts.isNotEmpty)
                      Column(
                        children: [
                          ..._alerts.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final alert = entry.value;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: alert['color'] as Color,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      CircleAvatar(
                                        radius: 18,
                                        backgroundColor: Colors.white,
                                        child: const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              alert['title'] as String,
                                              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(alert['subtitle'] as String),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.close, size: 18),
                                        splashRadius: 20,
                                        onPressed: () {
                                          setState(() {
                                            _alerts.removeAt(idx);
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    const SizedBox(height: 8),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Find your bus',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Search by bus number, stop name, or location.',
                                  style: theme.textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 16),
                                SegmentedButton<SearchMode>(
                                  segments: const [
                                    ButtonSegment(
                                      value: SearchMode.busNumber,
                                      label: Text('Bus #'),
                                      icon: Icon(Icons.directions_bus_outlined),
                                    ),
                                    ButtonSegment(
                                      value: SearchMode.stopName,
                                      label: Text('Stop'),
                                      icon: Icon(Icons.place_outlined),
                                    ),
                                    ButtonSegment(
                                      value: SearchMode.location,
                                      label: Text('Location'),
                                      icon: Icon(Icons.map_outlined),
                                    ),
                                  ],
                                  selected: <SearchMode>{_mode},
                                  onSelectionChanged: (selection) {
                                    setState(() {
                                      _mode = selection.first;
                                      _searchController.clear();
                                    });
                                  },
                                  showSelectedIcon: false,
                                ),
                                const SizedBox(height: 16),
                                TextField(
                                  controller: _searchController,
                                  decoration: InputDecoration(
                                    prefixIcon: Icon(_searchIcon),
                                    hintText: 'Search bus, stop, or location',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    filled: true,
                                  ),
                                  onChanged: (v) => _search(v),
                                ),
                                const SizedBox(height: 8),
                                if (_isSearching)
                                  const LinearProgressIndicator(minHeight: 2),
                                if (_suggestions.isNotEmpty)
                                  ..._suggestions.map((s) {
                                    return ListTile(
                                      title: Text(s['description'] as String? ?? ''),
                                      onTap: () => _selectSuggestion(s),
                                    );
                                  }),
                                const SizedBox(height: 16),
                                FilledButton(
                                  onPressed: _openSearchResults,
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size.fromHeight(52),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.search),
                                      SizedBox(width: 8),
                                      Text('Search'),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => const RoutePlannerScreen()),
                                    );
                                  },
                                  icon: const Icon(Icons.alt_route),
                                  label: const Text('Plan a Trip'),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(52),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                FilledButton.tonalIcon(
                                  onPressed: _openLiveMap,
                                  icon: const Icon(Icons.map_rounded),
                                  label: const Text('Open Live Map'),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size.fromHeight(52),
                                    textStyle: const TextStyle(fontSize: 16),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // ⭐ Saved Routes
                                InkWell(
                                  onTap: _openSavedRoutes,
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.amber.shade50,
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.05),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.star_border,
                                          color: Colors.amber.shade800,
                                          size: 32,
                                        ),
                                        const SizedBox(width: 12),
                                        const Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Saved Routes',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 16,
                                                ),
                                              ),
                                              SizedBox(height: 4),
                                              Text('Your favorite routes & stops'),
                                            ],
                                          ),
                                        ),
                                        const Icon(Icons.chevron_right),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                InkWell(
                                  onTap: () {
                                    Navigator.pushNamed(context, '/tickets');
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade50,
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.05),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.confirmation_num_outlined, color: Colors.blue, size: 32),
                                        const SizedBox(width: 12),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: const [
                                            Text('My Tickets', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                                            SizedBox(height: 4),
                                            Text('Tickets & monthly passes'),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _openSos,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                      child: const Text('SOS Emergency'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

