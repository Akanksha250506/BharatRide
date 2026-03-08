import 'package:flutter/material.dart';
import 'ticket_screen.dart';
import '../services/local_storage.dart';
import 'dart:math';

class TicketHistoryScreen extends StatefulWidget {
  const TicketHistoryScreen({super.key});

  @override
  State<TicketHistoryScreen> createState() => _TicketHistoryScreenState();
}

class _TicketHistoryScreenState extends State<TicketHistoryScreen> {
  bool _loading = true;
  List<Map<String, String>> _tickets = [];

  @override
  void initState() {
    super.initState();
    _loadTickets();
  }

  Future<void> _loadTickets() async {
    setState(() => _loading = true);
    final t = await LocalStorage.getTickets();
    if (mounted) {
      setState(() {
        _tickets = t;
        _loading = false;
      });
    }
  }

  Color statusColor(String status) =>
      status.toLowerCase() == 'completed' ? Colors.green : Colors.red;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Trips'), centerTitle: true),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add sample ticket',
        child: const Icon(Icons.add),
        onPressed: () async {
          // Create a sample ticket and save it for testing
          final id = DateTime.now().millisecondsSinceEpoch.toString();
          final sample = {
            'id': id,
            'bus': (100 + Random().nextInt(900)).toString(),
            'from': 'Sample A',
            'to': 'Sample B',
            'date': DateTime.now().toString().split(' ').first,
            'time': '${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')}',
            'status': 'Completed',
          };
          await LocalStorage.saveTicket(sample);
          await _loadTickets();
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sample ticket added')));
        },
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _tickets.isEmpty
                ? Center(
                    child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.history, size: 48, color: Colors.grey),
                        const SizedBox(height: 12),
                        const Text('No trips yet',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        const Text('Your completed trips will show here.'),
                      ],
                    ),
                  ))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _tickets.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final trip = _tickets[index];
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => TicketScreen(ticket: trip)),
                          );
                        },
                        child: Card(
                          elevation: 3,
                          shadowColor: const Color.fromRGBO(0, 0, 0, 0.08),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Bus ${trip['bus']}',
                                          style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700)),
                                      const SizedBox(height: 6),
                                      Text('${trip['from']} → ${trip['to']}',
                                          style: const TextStyle(fontSize: 14)),
                                      const SizedBox(height: 6),
                                      Text(trip['date'] ?? '',
                                          style: const TextStyle(
                                              color: Colors.black54)),
                                      const SizedBox(height: 4),
                                      Text(trip['time'] ?? '',
                                          style: const TextStyle(
                                              color: Colors.black54)),
                                    ],
                                  ),
                                ),
                                Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: statusColor(trip['status'] ?? '')
                                            .withAlpha(25),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        trip['status'] ?? '',
                                        style: TextStyle(
                                          color: statusColor(trip['status'] ?? ''),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                                      tooltip: 'Delete ticket',
                                      onPressed: () async {
                                        final confirm = await showDialog<bool>(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            title: const Text('Delete Ticket'),
                                            content: const Text('Are you sure you want to delete this ticket?'),
                                            actions: [
                                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
                                              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yes')),
                                            ],
                                          ),
                                        );
                                        if (confirm == true) {
                                          final id = trip['id'] ?? '';
                                          await LocalStorage.removeTicket(id);
                                          await _loadTickets();
                                          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ticket deleted')));
                                        }
                                      },
                                    ),
                                  ],
                                ),
                               ],
                             ),
                           ),
                         ),
                       );
                     },
                   ),
      ),
    );
  }
}
