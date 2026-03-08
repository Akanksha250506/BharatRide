import 'package:flutter/material.dart';

class TicketsScreen extends StatelessWidget {
  const TicketsScreen({super.key});

  void _showSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tickets'),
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
                  _SectionTitle('Active Ticket', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  _ActiveTicketCard(theme: theme),
                  const SizedBox(height: 18),
                  _SectionTitle('Bus Pass', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  _MonthlyPassCard(theme: theme),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.add_card),
                      label: const Text('Buy New Pass'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      onPressed: () => _showSnack(context, 'Purchase feature coming soon'),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Previous Tickets',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    elevation: 2,
                    shadowColor: Colors.black.withAlpha(20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      children: const [
                        _PastTicketTile(
                          route: 'Bus Route 23A',
                          date: '12 May 2024',
                        ),
                        Divider(height: 1),
                        _PastTicketTile(
                          route: 'Bus Route 310',
                          date: '10 May 2024',
                        ),
                        Divider(height: 1),
                        _PastTicketTile(
                          route: 'Bus Route 201',
                          date: '05 May 2024',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const _SectionTitle(this.text, {this.style});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: style ?? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
    );
  }
}

class _ActiveTicketCard extends StatelessWidget {
  final ThemeData theme;

  const _ActiveTicketCard({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(46),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'ACTIVE TICKET',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white.withAlpha(230),
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.directions_bus_rounded, color: Colors.white, size: 22),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Bus Route 23A',
              style: theme.textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Mumbai Central → Bandra',
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white.withAlpha(235)),
            ),
            const SizedBox(height: 16),
            Divider(color: Colors.white.withAlpha(64), height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Valid Today',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withAlpha(235),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  'Ticket ID: BR123456',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withAlpha(235),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthlyPassCard extends StatelessWidget {
  final ThemeData theme;

  const _MonthlyPassCard({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF6A1B9A), Color(0xFFE1BEE7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(31),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 46,
              width: 46,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(64),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.credit_card, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Monthly Pass',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'All Mumbai Routes',
                    style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white.withAlpha(235)),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Expires in 12 days',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFFFFEBEE),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Chip(
                    label: const Text('Student Discount'),
                    side: BorderSide(color: Colors.white.withAlpha(89)),
                    backgroundColor: Colors.white.withAlpha(46),
                    labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PastTicketTile extends StatelessWidget {
  final String route;
  final String date;

  const _PastTicketTile({required this.route, required this.date});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      leading: const Icon(Icons.confirmation_num_outlined),
      title: Text(route, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(date, style: theme.textTheme.bodySmall),
      trailing: const Icon(Icons.check_circle, color: Colors.green),
    );
  }
}

