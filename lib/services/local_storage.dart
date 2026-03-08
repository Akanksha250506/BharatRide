import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorage {
  static const _roleKey = 'user_role';
  static const _savedRoutesKey = 'saved_routes';
  static const _themeKey = 'dark_mode';
  static const _localeKey = 'app_locale';
  static const _sosContactsKey = 'sos_contacts';
  static const _driverLiveKey = 'driver_live';
  static const _emergencyNotificationsKey = 'emergency_notifications';
  static const _passengerCountKey = 'passenger_count';
  static const _profileKey = 'user_profile';
  static const _ticketsKey = 'saved_tickets';

  static Future<void> setRole(String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_roleKey, role);
  }

  static Future<String?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_roleKey);
  }

  static Future<void> clearRole() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_roleKey);
  }

  static Future<List<Map<String, String>>> getSavedRoutes() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_savedRoutesKey) ?? [];
    return raw
        .map((e) {
          try {
            final decoded = Map<String, dynamic>.from(jsonDecode(e) as Map);
            return decoded.map((k, v) => MapEntry(k, v?.toString() ?? ''));
          } catch (_) {
            return <String, String>{};
          }
        })
        .where((m) => m.isNotEmpty)
        .toList();
  }

  static Future<void> saveRoute(Map<String, String> route) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await getSavedRoutes();
    final number = route['number'] ?? '';
    // Avoid duplicates by bus number
    if (number.isNotEmpty && existing.any((r) => (r['number'] ?? '') == number)) {
      return;
    }
    existing.add(route);
    final encoded = existing.map((m) => jsonEncode(m)).toList();
    await prefs.setStringList(_savedRoutesKey, encoded);
  }

  static Future<void> removeRoute(String number) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await getSavedRoutes();
    final filtered = existing.where((r) => (r['number'] ?? '') != number).toList();
    await prefs.setStringList(_savedRoutesKey, filtered.map((m) => jsonEncode(m)).toList());
  }

  static Future<void> setDarkMode(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themeKey, isDark);
  }

  static Future<bool> getDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_themeKey) ?? false;
  }

  static Future<void> setLocale(String? code) async {
    final prefs = await SharedPreferences.getInstance();
    if (code == null || code.isEmpty) {
      await prefs.remove(_localeKey);
    } else {
      await prefs.setString(_localeKey, code);
    }
  }

  static Future<String?> getLocale() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_localeKey);
  }

  static Future<void> setSosContacts(List<Map<String, String>> contacts) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = contacts.map((m) => jsonEncode(m)).toList();
    await prefs.setStringList(_sosContactsKey, encoded);
  }

  static Future<List<Map<String, String>>> getSosContacts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_sosContactsKey) ?? [];
    return raw
        .map((e) {
          try {
            final decoded = Map<String, dynamic>.from(jsonDecode(e) as Map);
            return decoded.map((k, v) => MapEntry(k, v?.toString() ?? ''));
          } catch (_) {
            return <String, String>{};
          }
        })
        .where((m) => m.isNotEmpty)
        .toList();
  }

  static Future<void> setDriverLive(Map<String, dynamic> payload) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_driverLiveKey, jsonEncode(payload));
  }

  static Future<Map<String, dynamic>?> getDriverLive() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_driverLiveKey);
    if (raw == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearDriverLive() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_driverLiveKey);
  }

  static Future<void> addEmergencyNotification(Map<String, String> notification) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_emergencyNotificationsKey) ?? [];
    raw.add(jsonEncode(notification));
    await prefs.setStringList(_emergencyNotificationsKey, raw);
  }

  static Future<List<Map<String, String>>> getEmergencyNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_emergencyNotificationsKey) ?? [];
    return raw
        .map((e) {
          try {
            final decoded = Map<String, dynamic>.from(jsonDecode(e) as Map);
            return decoded.map((k, v) => MapEntry(k, v?.toString() ?? ''));
          } catch (_) {
            return <String, String>{};
          }
        })
        .where((m) => m.isNotEmpty)
        .toList();
  }

  static Future<void> clearEmergencyNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_emergencyNotificationsKey);
  }

  static Future<void> setPassengerCount(String busNumber, int count) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_passengerCountKey);
    Map<String, dynamic> map = {};
    if (raw != null) {
      try {
        map = Map<String, dynamic>.from(jsonDecode(raw));
      } catch (_) {}
    }
    map[busNumber] = count;
    await prefs.setString(_passengerCountKey, jsonEncode(map));
  }

  static Future<int?> getPassengerCount(String busNumber) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_passengerCountKey);
    if (raw == null) return null;
    try {
      final map = Map<String, dynamic>.from(jsonDecode(raw));
      if (map.containsKey(busNumber)) {
        return int.tryParse(map[busNumber].toString());
      }
    } catch (_) {}
    return null;
  }

  static Future<void> setProfile(Map<String, dynamic> profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile));
  }

  static Future<Map<String, dynamic>?> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileKey);
    if (raw == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveTicket(Map<String, String> ticket) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_ticketsKey) ?? [];
    raw.add(jsonEncode(ticket));
    await prefs.setStringList(_ticketsKey, raw);
  }

  static Future<List<Map<String, String>>> getTickets() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_ticketsKey) ?? [];
    return raw
        .map((e) {
          try {
            final decoded = Map<String, dynamic>.from(jsonDecode(e) as Map);
            return decoded.map((k, v) => MapEntry(k, v?.toString() ?? ''));
          } catch (_) {
            return <String, String>{};
          }
        })
        .where((m) => m.isNotEmpty)
        .toList();
  }

  static Future<void> removeTicket(String ticketId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_ticketsKey) ?? [];
    final filtered = raw.where((e) {
      try {
        final decoded = Map<String, dynamic>.from(jsonDecode(e) as Map);
        return decoded['id']?.toString() != ticketId;
      } catch (_) {
        return true;
      }
    }).toList();
    await prefs.setStringList(_ticketsKey, filtered);
  }

  static Future<void> clearTickets() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_ticketsKey);
  }
}
