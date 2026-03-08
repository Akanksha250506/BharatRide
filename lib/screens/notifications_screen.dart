import 'package:flutter/material.dart';
import '../services/local_storage.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, String>> _notifications = [];

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    final saved = await LocalStorage.getEmergencyNotifications();
    // Remove demo notifications from storage
    final filtered = saved.where((item) {
      final title = item['title']?.toLowerCase() ?? '';
      final message = item['message']?.toLowerCase() ?? '';
      return !(title.contains('demo') || message.contains('demo'));
    }).toList();
    if (filtered.length != saved.length) {
      // If demo notifications were found, clear and save only real ones
      await LocalStorage.clearEmergencyNotifications();
      for (final item in filtered) {
        await LocalStorage.addEmergencyNotification(item);
      }
    }
    setState(() {
      _notifications = filtered;
    });
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _clearAll() async {
    await LocalStorage.clearEmergencyNotifications();
    setState(() {
      _notifications.clear();
    });
    _showSnack('All notifications cleared');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: _loadNotifications,
          ),
          IconButton(
            tooltip: 'Clear All',
            icon: const Icon(Icons.delete_sweep),
            onPressed: _clearAll,
          ),
        ],
      ),
      body: SafeArea(
        child: _notifications.isEmpty
            ? const _EmptyState()
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _notifications.length,
                itemBuilder: (context, index) {
                  final item = _notifications[index];
                  final String type = item['type'] ?? 'update';
                  final bool unread = (item['unread'] ?? 'false') == 'true';

                  final (_NotificationVisuals visuals) =
                      _NotificationVisuals.fromType(type, theme.colorScheme);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Dismissible(
                      key: ValueKey('${item['title']}-${item['time']}-$index'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.delete_outline,
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                      onDismissed: (_) {
                        setState(() {
                          _notifications.removeAt(index);
                        });
                        _showSnack('Notification removed');
                      },
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Card(
                            elevation: 2,
                            shadowColor: Colors.black.withAlpha(20),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    backgroundColor: visuals.bg,
                                    child: Icon(visuals.icon, color: visuals.fg),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item['title'] ?? '',
                                          style: theme.textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          item['message'] ?? '',
                                          style: theme.textTheme.bodyMedium?.copyWith(
                                            color: theme.colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    item['time'] ?? '',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (unread)
                            Positioned(
                              right: 10,
                              top: 10,
                              child: Container(
                                height: 10,
                                width: 10,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                              ),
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

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notifications_off, size: 72, color: theme.colorScheme.outline),
            const SizedBox(height: 12),
            Text(
              'No notifications yet',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationVisuals {
  final IconData icon;
  final Color fg;
  final Color bg;

  const _NotificationVisuals({required this.icon, required this.fg, required this.bg});

  factory _NotificationVisuals.fromType(String type, ColorScheme scheme) {
    switch (type) {
      case 'arrival':
        return _NotificationVisuals(
          icon: Icons.directions_bus,
          fg: Colors.green.shade700,
          bg: Colors.green.shade50,
        );
      case 'delay':
        return _NotificationVisuals(
          icon: Icons.warning_amber,
          fg: Colors.orange.shade700,
          bg: Colors.orange.shade50,
        );
      case 'update':
      default:
        return _NotificationVisuals(
          icon: Icons.info_outline,
          fg: scheme.primary,
          bg: scheme.primaryContainer.withAlpha(89),
        );
    }
  }
}
