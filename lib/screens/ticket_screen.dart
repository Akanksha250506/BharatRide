import 'package:flutter/material.dart';

class TicketScreen extends StatelessWidget {
  const TicketScreen({super.key, this.ticket});
  final Map<String, String>? ticket;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final bus = ticket?['bus'] ?? '23A';
    final from = ticket?['from'] ?? 'Kurla';
    final to = ticket?['to'] ?? 'Andheri';
    final date = ticket?['date'] ?? 'Today';
    final time = ticket?['time'] ?? '8:30 AM';
    final id = ticket?['id'] ?? '#BR123456';

    return Scaffold(
      appBar: AppBar(title: Text('Ticket - $bus')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 6,
                shadowColor: const Color.fromRGBO(0, 0, 0, 0.12),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Bus Number: $bus',
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      _ticketRow('From', from, theme),
                      const SizedBox(height: 10),
                      _ticketRow('To', to, theme),
                      const SizedBox(height: 10),
                      _ticketRow('Date', date, theme),
                      const SizedBox(height: 10),
                      _ticketRow('Time', time, theme),
                      const SizedBox(height: 24),
                      Container(
                        height: 180,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade300, width: 1.5),
                          color: Colors.grey.shade100,
                        ),
                        child: const Center(
                          child: Text(
                            'QR CODE',
                            style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Ticket ID: $id',
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () {},
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          child: const Text('Download Ticket'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ticketRow(String label, String value, ThemeData theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey[700])),
        Text(
          value,
          style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
