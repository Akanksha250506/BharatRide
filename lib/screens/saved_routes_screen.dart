import 'package:flutter/material.dart';
import '../services/local_storage.dart';

class SavedRoutesScreen extends StatefulWidget {
  const SavedRoutesScreen({super.key});

  @override
  State<SavedRoutesScreen> createState() => _SavedRoutesScreenState();
}

class _SavedRoutesScreenState extends State<SavedRoutesScreen> {
  final List<Map<String, String>> _routes = [];

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final saved = await LocalStorage.getSavedRoutes();
    setState(() {
      _routes
        ..clear()
        ..addAll(saved);
    });
  }

  void _removeRoute(int index) async {
    final removed = _routes[index];
    final number = removed['number'] ?? '';
    setState(() {
      _routes.removeAt(index);
    });
    if (number.isNotEmpty) {
      await LocalStorage.removeRoute(number);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Removed ${removed["number"] ?? 'route'} from saved'),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 10),
      child: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    );
  }

  Card _tileCard({required Widget child}) {
    return Card(
      elevation: 2,
      shadowColor: Colors.black.withAlpha(20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEmpty = _routes.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Routes'),
      ),
      body: SafeArea(
        child: isEmpty
            ? const Center(
                child: Text(
                  '⭐ No saved routes yet',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _sectionTitle('Favorite Bus Routes'),
                  ..._routes.asMap().entries.map((entry) {
                    final index = entry.key;
                    final route = entry.value;

                    return _tileCard(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFE3F2FD),
                          child: Icon(Icons.directions_bus, color: Colors.blue),
                        ),
                        title: Text(
                          route['number'] ?? '',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Text(route['name'] ?? ''),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            IconButton(
                              tooltip: 'Remove',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _removeRoute(index),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        onTap: () {
                          // Placeholder for route details
                        },
                      ),
                    );
                  }),
                ],
              ),
      ),
    );
  }
}
