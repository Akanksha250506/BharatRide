import 'package:flutter/material.dart';
import '../services/local_storage.dart';

import 'live_map_screen.dart';

class LiveBusTrackingScreen extends StatefulWidget {
  final String busNumber;
  final String? stopName;

  const LiveBusTrackingScreen({
    super.key,
    required this.busNumber,
    this.stopName,
  });

  @override
  State<LiveBusTrackingScreen> createState() => _LiveBusTrackingScreenState();
}

class _LiveBusTrackingScreenState extends State<LiveBusTrackingScreen> {
  int? _passengerCount;

  @override
  void initState() {
    super.initState();
    _loadPassengerCount();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadPassengerCount();
  }

  Future<void> _loadPassengerCount() async {
    print('DEBUG: Fetching passenger count for bus number: \'${widget.busNumber}\'');
    final count = await LocalStorage.getPassengerCount(widget.busNumber);
    print('DEBUG: Got passenger count: \'$count\'');
    setState(() {
      _passengerCount = count;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Bus Tracking'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Passenger Count',
            onPressed: _loadPassengerCount,
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                elevation: 2,
                shadowColor: Colors.black.withAlpha(20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: Color(0xFFE8F1FF),
                                child: Icon(Icons.directions_bus_rounded, color: Colors.blue),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Bus ${widget.busNumber}',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Live GPS tracking is active. Location updates in real-time.',
                            style: TextStyle(color: Colors.green.shade700),
                          ),
                          if (widget.stopName != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              'Requested from stop: ${widget.stopName}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ],
                      ),
                      const Spacer(),
                      // Passenger count badge
                      Container(
                        margin: const EdgeInsets.only(top: 4, right: 2),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.people, size: 18, color: Colors.blue),
                            const SizedBox(width: 4),
                            Text(
                              (_passengerCount ?? 0).toString(),
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Card(
                  elevation: 1,
                  shadowColor: Colors.black.withAlpha(16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Status',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 12),
                        _statusRow('Next stop', 'MG Road'),
                        const SizedBox(height: 10),
                        _statusRow('ETA', '5 mins'),
                        const SizedBox(height: 10),
                        _statusRow('Occupancy', _passengerCount != null ? _passengerCount.toString() : 'Unknown'),
                        const Spacer(),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.tonalIcon(
                            icon: const Icon(Icons.map_outlined),
                            label: const Text('Open Live Map'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => LiveMapScreen(
                                    // Pass bus number as busDocId so LiveMapScreen can subscribe to Firestore doc
                                    busDocId: widget.busNumber,
                                    // also include stopName if provided (optional)
                                    stopName: widget.stopName,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        Text(value),
      ],
    );
  }
}
