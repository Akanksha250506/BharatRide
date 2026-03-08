import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class ApiService {
  ApiService._();
  static final ApiService _instance = ApiService._();
  factory ApiService() => _instance;

  // Use dart-define to pick API base URL; defaults to Android emulator host.
  final String baseUrl = const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3001',
  );
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<Map<String, String>> _headers() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Not authenticated');
    }
    final token = await user.getIdToken();
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  void _handleError(http.Response res) {
    if (res.statusCode == 401) {
      throw Exception('Unauthorized');
    }
    if (res.statusCode >= 500) {
      throw Exception('Server error');
    }
  }

  Future<Map<String, dynamic>> syncUser() async {
    final url = Uri.parse('$baseUrl/users/sync');
    try {
      final response = await http.post(url, headers: await _headers()).timeout(const Duration(seconds: 5));
      _handleError(response);
      return jsonDecode(response.body) as Map<String, dynamic>;
    } on TimeoutException {
      throw Exception('Sync timed out');
    } catch (e) {
      throw Exception('Sync failed: $e');
    }
  }

  Future<Map<String, dynamic>> updateRole(String role) async {
    final url = Uri.parse('$baseUrl/users/role');
    try {
      final response = await http.post(
        url,
        headers: await _headers(),
        body: jsonEncode({'role': role}),
      ).timeout(const Duration(seconds: 8));
      _handleError(response);
      return jsonDecode(response.body) as Map<String, dynamic>;
    } on TimeoutException {
      throw Exception('Role update timed out');
    } catch (e) {
      throw Exception('Role update failed: $e');
    }
  }

  // GOOGLE PLACES API KEY
  static const String _googleApiKey = 'AIzaSyCSoeBp3XSAoI-0PFdVQ8CbVJKdHGOUd_8';

  // Official Google Places Autocomplete
  Future<Map<String, dynamic>> autocomplete(String query) async {
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/autocomplete/json?input=${Uri.encodeComponent(query)}&key=$_googleApiKey&components=country:in',
    );
    final response = await http.get(url);
    debugPrint('Autocomplete response: ${response.body}');
    if (response.statusCode != 200) {
      throw Exception('Failed to fetch autocomplete: ${response.statusCode}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (data['status'] != 'OK') {
      throw Exception('Google Places error: ${data['status']} ${data['error_message'] ?? ''}');
    }
    return data;
  }

  // Official Google Place Details
  Future<Map<String, dynamic>> getPlaceDetails(String placeId) async {
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&key=$_googleApiKey',
    );
    final response = await http.get(url);
    debugPrint('Place details response: ${response.body}');
    if (response.statusCode != 200) {
      throw Exception('Failed to fetch place details: ${response.statusCode}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (data['status'] != 'OK') {
      throw Exception('Google Place Details error: ${data['status']} ${data['error_message'] ?? ''}');
    }
    return data;
  }

  Future<Map<String, dynamic>> getProfile() async {
    final url = Uri.parse('$baseUrl/users/me');
    try {
      final response = await http.get(url, headers: await _headers()).timeout(const Duration(seconds: 8));
      _handleError(response);
      return jsonDecode(response.body) as Map<String, dynamic>;
    } on TimeoutException {
      throw Exception('Profile load timed out');
    } catch (e) {
      throw Exception('Profile load failed: $e');
    }
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> payload) async {
    final url = Uri.parse('$baseUrl/users/profile');
    debugPrint('Calling updateProfile at: ${url.toString()}');
    try {
      final response = await http.put(
        url,
        headers: await _headers(),
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 8));
      _handleError(response);
      return jsonDecode(response.body) as Map<String, dynamic>;
    } on TimeoutException {
      throw Exception('Profile update timed out');
    } catch (e) {
      throw Exception('Profile update failed: $e');
    }
  }
}
