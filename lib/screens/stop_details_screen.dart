import 'package:flutter/material.dart';

import 'live_map_screen.dart';

class StopDetailsScreen extends StatelessWidget {
  final String stopName;

  const StopDetailsScreen({super.key, required this.stopName});

  @override
  Widget build(BuildContext context) {
    // Dummy coordinate for UI-only mode.
    const stopLat = 19.0760;
    const stopLng = 72.8777;
    final theme = Theme.of(context);

    final arrivingBuses = <Map<String, String>>[
      {
        'bus': '23A',
        'route': 'Andheri → Dadar',
        'eta': '5 min',
        'nextStop': 'Mahim',
      },
      {
        'bus': '310',
        'route': 'Kurla → Worli',
        'eta': '12 min',
        'nextStop': 'Bandra',
      },
      {
        'bus': '402',
        'route': 'Thane → Andheri',
        'eta': '18 min',
        'nextStop': 'Sion',
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(stopName),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    elevation: 2,
                    shadowColor: Colors.black.withAlpha(20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            stopName,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Bus Stop',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '19.0760°N, 72.8777°E',
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Buses Arriving',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: arrivingBuses.length,
                    itemBuilder: (context, index) {
                      final bus = arrivingBuses[index];
                      final busNo = bus['bus'] ?? '';
                      final route = bus['route'] ?? '';
                      final eta = bus['eta'] ?? '';
                      final nextStop = bus['nextStop'] ?? '';

                      return Card(
                        elevation: 1.5,
                        shadowColor: Colors.black.withAlpha(18),
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const CircleAvatar(
                                    radius: 20,
                                    backgroundColor: Color(0xFFE8F1FF),
                                    child: Icon(
                                      Icons.directions_bus_rounded,
                                      color: Colors.blue,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Bus $busNo',
                                                style: theme.textTheme.titleMedium?.copyWith(
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 6,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFE8F5E9),
                                                borderRadius: BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                eta,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  color: Color(0xFF2E7D32),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          route,
                                          style: theme.textTheme.bodyMedium?.copyWith(
                                            color: theme.colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Next Stop: $nextStop',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      icon: const Icon(Icons.my_location_outlined),
                                      label: const Text('Track'),
                                      style: OutlinedButton.styleFrom(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                      ),
                                      onPressed: () {
                                        // UI-only tracking.
                                        // If you later add a real LiveBusTrackingScreen, register a named route
                                        // like '/live-tracking' and this will start working without changing UI here.

                                        // Try named route first (if registered), otherwise fallback to LiveMapScreen.
                                        try {
                                          Navigator.pushNamed(
                                            context,
                                            '/live-tracking',
                                            arguments: {
                                              'busNumber': busNo,
                                              'stopName': stopName,
                                            },
                                          );
                                        } catch (_) {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => const LiveMapScreen(),
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              )
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: const Text('Set Alert for This Stop'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(
                            const SnackBar(content: Text('Arrival alerts enabled')),
                          );
                      },
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('View on Map'),
                    onPressed: () {
                      // UI-only: navigate to LiveMapScreen. We pass coords so LiveMapScreen can
                      // optionally center on this stop later.
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LiveMapScreen(),
                          settings: const RouteSettings(
                            arguments: {
                              'lat': stopLat,
                              'lng': stopLng,
                              'stopName': 'Stop',
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

