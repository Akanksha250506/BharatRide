import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'ticket_history_screen.dart';
import 'settings_screen.dart';
import '../services/local_storage.dart';
import 'role_selection_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController(text: '');
  final _ageController = TextEditingController(text: '');
  final _emailController = TextEditingController(text: '');
  final _phoneController = TextEditingController(text: '');
  final _addressController = TextEditingController(text: '');
  final _cityController = TextEditingController(text: '');
  String _gender = 'Prefer not to say';
  // Render immediately; load data asynchronously to avoid blocking UI when opening profile
  bool _loading = false;
  bool _saving = false;
  String _locationText = 'Tap to fetch location';

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user?.phoneNumber != null && user!.phoneNumber!.isNotEmpty) {
      _phoneController.text = user.phoneNumber!;
    }
    // Load cached profile synchronously for instant UI
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final cached = await LocalStorage.getProfile();
      if (cached != null) {
        setState(() {
          _nameController.text = cached['name'] ?? '';
          _emailController.text = cached['email'] ?? '';
          _gender = cached['gender'] ?? _gender;
          _addressController.text = cached['address'] ?? '';
          _cityController.text = cached['city'] ?? '';
          final ageVal = cached['age'];
          _ageController.text = ageVal != null ? ageVal.toString() : '';
          if ((cached['phone'] ?? '').toString().isNotEmpty) {
            _phoneController.text = cached['phone'];
          }
        });
      }
      // Defer heavy work until after first frame so screen appears instantly
      _loadProfile();
    });
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('No signed-in user');
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get().timeout(const Duration(seconds: 5));
      final profile = doc.exists && doc.data() != null ? Map<String, dynamic>.from(doc.data()!) : <String, dynamic>{};
      setState(() {
        _nameController.text = profile['name'] ?? '';
        _emailController.text = profile['email'] ?? '';
        _gender = profile['gender'] ?? _gender;
        _addressController.text = profile['address'] ?? '';
        _cityController.text = profile['city'] ?? '';
        final ageVal = profile['age'];
        _ageController.text = ageVal != null ? ageVal.toString() : '';
        if ((profile['phone'] ?? '').toString().isNotEmpty) {
          _phoneController.text = profile['phone'];
        }
        _loading = false;
      });
      // Cache profile locally for faster next load
      await LocalStorage.setProfile(profile);
    } catch (e) {
      // Ignore profile load errors; leave defaults in place and log for debugging
      debugPrint('Profile load failed: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadLocation() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever || permission == LocationPermission.denied) {
        setState(() => _locationText = 'Location permission denied');
        return;
      }
      // Request location with a timeout so the UI doesn't hang while GPS warms up
      final position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high)
          .timeout(const Duration(seconds: 5));
      if (mounted) setState(() => _locationText = 'Lat ${position.latitude.toStringAsFixed(4)}, Lon ${position.longitude.toStringAsFixed(4)}');
    } catch (e) {
      debugPrint('Location load failed: $e');
      if (mounted) setState(() => _locationText = 'Location unavailable');
    }
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Not signed in');

      // Debug: log uid so we can confirm which identity is attempting the write
      debugPrint('Saving profile for uid=${user.uid}');

      final Map<String, dynamic> payload = {
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'gender': _gender,
        'address': _addressController.text.trim(),
        'city': _cityController.text.trim(),
        'phone': _phoneController.text.trim(),
      };
      final ageText = _ageController.text.trim();
      if (ageText.isNotEmpty) {
        final parsed = int.tryParse(ageText);
        if (parsed != null) payload['age'] = parsed;
      }
      // Save to Firestore under collection 'users' with doc = uid. Use merge so we don't overwrite unrelated fields.
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(payload, SetOptions(merge: true))
          .timeout(const Duration(seconds: 6));
      // Update FirebaseAuth display name if changed
      if ((user.displayName ?? '') != (payload['name'] ?? '')) {
        await user.updateDisplayName(payload['name']?.toString());
      }
      // Update local cache as well
      await LocalStorage.setProfile(payload);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile Saved')),
      );
    } on TimeoutException catch (_) {
      if (!mounted) return;
      debugPrint('Profile save failed: TimeoutException');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Save failed: Network timeout. Please check your connection and try again.')),
      );
    } on FirebaseException catch (fe) {
      // Firestore-specific error (likely permission denied)
      debugPrint('FirebaseException while saving profile: code=${fe.code}, message=${fe.message}');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Firebase error: ${fe.code} - ${fe.message}')),
      );
    } catch (e) {
      if (!mounted) return;
      debugPrint('Profile save failed: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: ${e.toString()}')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _logout() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, color: Colors.blue),
                          const SizedBox(width: 8),
                          Expanded(child: Text(_locationText)),
                          IconButton(
                            icon: const Icon(Icons.my_location),
                            tooltip: 'Fetch current location',
                            onPressed: _loadLocation,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const CircleAvatar(
                        radius: 40,
                        child: Text('A', style: TextStyle(fontSize: 32)),
                      ),
                      const SizedBox(height: 8),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _nameController,
                        decoration: _profileDecoration('Name'),
                        validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _ageController,
                        keyboardType: TextInputType.number,
                        decoration: _profileDecoration('Age'),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _gender,
                        decoration: _profileDecoration('Gender'),
                        items: const [
                          DropdownMenuItem(value: 'Male', child: Text('Male')),
                          DropdownMenuItem(value: 'Female', child: Text('Female')),
                          DropdownMenuItem(value: 'Non-binary', child: Text('Non-binary')),
                          DropdownMenuItem(value: 'Prefer not to say', child: Text('Prefer not to say')),
                        ],
                        onChanged: (val) => setState(() => _gender = val ?? _gender),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: _profileDecoration('Email'),
                        validator: (v) => (v != null && v.contains('@')) ? null : 'Invalid email',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: _profileDecoration('Phone Number'),
                        validator: (v) => (v != null && v.length >= 10) ? null : 'Enter a valid number',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _addressController,
                        decoration: _profileDecoration('Address'),
                        validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _cityController,
                        decoration: _profileDecoration('City'),
                        validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 20),
                      Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 1,
                        child: ListTile(
                          leading: const Icon(Icons.history),
                          title: const Text('My Trips', style: TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: const Text('View your past journeys'),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const TicketHistoryScreen()),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      Card(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 1,
                        child: ListTile(
                          leading: const Icon(Icons.settings),
                          title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: const Text('App preferences'),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const SettingsScreen()),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _saving ? null : _saveProfile,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Save'),
                      ),
                      const SizedBox(height: 12),
                      const SizedBox(height: 8),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _logout,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.red.shade50,
                          foregroundColor: Colors.red,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text('Logout'),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  InputDecoration _profileDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      filled: true,
    );
  }
}
