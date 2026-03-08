import 'package:flutter/material.dart';
import '../services/geojson_service.dart';
import '../services/local_storage.dart';

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({super.key});

  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen> {
  bool _loadingAction = false;

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Driver Dashboard"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.pushNamedAndRemoveUntil(context, '/role', (route) => false);
            },
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Welcome Driver 👋",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            _dashboardCard(context, Icons.route, "Start Trip", () {
              if (_loadingAction) return;
              Navigator.pushNamed(context, '/driver-route-select');
            }),
            _dashboardCard(context, Icons.location_on, "Live Location Sharing", () async {
              if (_loadingAction) return;
              await _handleLiveSharing();
            }),
            _dashboardCard(context, Icons.people, "Passenger Count", () async {
              if (_loadingAction) return;
              await _handlePassengerCount();
            }),
            _dashboardCard(context, Icons.warning, "Report Emergency", () async {
              if (_loadingAction) return;
              await _handleReportEmergency();
            }),
          ],
        ),
      ),
    );
  }

  Widget _dashboardCard(
    BuildContext context,
    IconData icon,
    String title,
    VoidCallback onTap,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: Icon(icon, size: 30, color: Colors.blue),
        title: Text(title),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }

  Future<void> _handleLiveSharing() async {
    // Navigate to the route selection screen which handles everything:
    // bus selection, Firestore live sharing, and stop controls.
    Navigator.pushNamed(context, '/driver-route-select');
  }

  Future<void> _handlePassengerCount() async {
    setState(() => _loadingAction = true);
    try {
      final routes = await GeoJsonService.loadBusRoutes();
      if (routes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No routes available')));
        setState(() => _loadingAction = false);
        return;
      }
      final pick = await showModalBottomSheet<Map<String, String>>(context: context, builder: (ctx) {
        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemBuilder: (context, index) {
            final r = routes[index];
            final number = r['BUS NUMBER'] ?? '';
            final from = (r['FROM (source)'] ?? '').toString();
            final to = (r['TO (destination)'] ?? '').toString();
            return ListTile(
              leading: const Icon(Icons.directions_bus, color: Colors.blue),
              title: Text('$number — $from → $to'),
              onTap: () => Navigator.pop(context, {'number': number, 'from': from, 'to': to}),
            );
          },
          separatorBuilder: (_, _) => const Divider(),
          itemCount: routes.length,
        );
      });
      if (pick == null) { setState(() => _loadingAction = false); return; }

      final controller = TextEditingController();
      final result = await showDialog<int>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Enter Passenger Count'),
        content: TextField(controller: controller, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'Number of passengers')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(onPressed: () {
            final v = int.tryParse(controller.text);
            if (v != null && v >= 0) Navigator.pop(ctx, v);
          }, child: const Text('OK')),
        ],
      ));
      if (result != null) {
        await LocalStorage.setPassengerCount(pick['number'] ?? '', result);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Passenger count set to $result for ${pick['number']}')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to set passenger count: $e')));
    } finally {
      setState(() => _loadingAction = false);
    }
  }

  Future<void> _handleReportEmergency() async {
    setState(() => _loadingAction = true);
    try {
      final routes = await GeoJsonService.loadBusRoutes();
      if (routes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No routes available')));
        setState(() => _loadingAction = false);
        return;
      }
      final pick = await showModalBottomSheet<Map<String, String>>(context: context, builder: (ctx) {
        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemBuilder: (context, index) {
            final r = routes[index];
            final number = r['BUS NUMBER'] ?? '';
            final from = (r['FROM (source)'] ?? '').toString();
            final to = (r['TO (destination)'] ?? '').toString();
            return ListTile(
              leading: const Icon(Icons.directions_bus, color: Colors.blue),
              title: Text('$number — $from → $to'),
              onTap: () => Navigator.pop(context, {'number': number, 'from': from, 'to': to}),
            );
          },
          separatorBuilder: (_, _) => const Divider(),
          itemCount: routes.length,
        );
      });
      if (pick == null) { setState(() => _loadingAction = false); return; }

      final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Emergency'),
        content: Text('Report emergency for bus ${pick['number']}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yes')),
        ],
      ));
      if (confirm == true) {
        await LocalStorage.addEmergencyNotification({
          'type': 'emergency',
          'title': 'Emergency Reported',
          'message': 'Bus ${pick['number'] ?? ''} has reported an emergency!',
          'time': DateTime.now().toLocal().toString(),
          'unread': 'true',
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Emergency reported. Passengers will be notified.')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to report emergency: $e')));
    } finally {
      setState(() => _loadingAction = false);
    }
  }

}
