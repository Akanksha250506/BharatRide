import 'package:flutter/material.dart';
import 'live_map_screen.dart';

class RouteDetailsScreen extends StatelessWidget {
  final String busNumber;

  const RouteDetailsScreen({super.key, required this.busNumber});

  @override
  Widget build(BuildContext context) {
    final stops = [
      {'name': 'Central Station', 'eta': '5 mins'},
      {'name': 'MG Road', 'eta': '12 mins'},
      {'name': 'City Mall', 'eta': '18 mins'},
      {'name': 'Airport', 'eta': '30 mins'},
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Route Details')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                leading: const Icon(Icons.directions_bus),
                title: Text('Bus Number: $busNumber', style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Route overview'),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: stops.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final stop = stops[index];
                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ListTile(
                      leading: const Icon(Icons.place_outlined),
                      title: Text(stop['name']!),
                      subtitle: Text('Arrival: ${stop['eta']}'),
                      trailing: FilledButton.tonal(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const LiveMapScreen()),
                          );
                        },
                        child: const Text('Track Live Bus'),
                      ),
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
