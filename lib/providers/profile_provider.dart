import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';

class ProfileProvider extends ChangeNotifier {
  static const _key = 'user_profiles';

  List<UserProfile> _profiles = [];
  bool _loaded = false;

  List<UserProfile> get profiles => _profiles;
  UserProfile? get activeProfile =>
      _profiles.isEmpty ? null
          : _profiles.firstWhere(
              (p) => p.isActive,
          orElse: () => _profiles.first);

  ProfileProvider() { _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw   = prefs.getString(_key);
    if (raw != null) {
      final list = jsonDecode(raw) as List<dynamic>;
      _profiles  = list.map((j) =>
          UserProfile.fromJson(j as Map<String, dynamic>)).toList();
    } else {
      // First launch — use defaults
      _profiles = UserProfile.defaults;
      await _save();
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(_profiles.map((p) => p.toJson()).toList()),
    );
  }

  /// Add a brand new user profile
  Future<void> addProfile({
    required String name,
    required String role,
    required String emoji,
  }) async {
    final profile = UserProfile(
      id:       'user_${DateTime.now().millisecondsSinceEpoch}',
      name:     name,
      role:     role,
      emoji:    emoji,
      isActive: _profiles.isEmpty, // first user = active
    );
    _profiles.add(profile);
    notifyListeners();
    await _save();
  }

  /// Edit an existing profile
  Future<void> updateProfile({
    required String id,
    required String name,
    required String role,
    required String emoji,
  }) async {
    final idx = _profiles.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    _profiles[idx] = _profiles[idx].copyWith(
        name: name, role: role, emoji: emoji);
    notifyListeners();
    await _save();
  }

  /// Switch active user
  Future<void> setActive(String id) async {
    _profiles = _profiles.map((p) =>
        p.copyWith(isActive: p.id == id)).toList();
    notifyListeners();
    await _save();
  }

  /// Delete a profile (can't delete if only one left)
  Future<void> deleteProfile(String id) async {
    if (_profiles.length <= 1) return;
    final wasActive = _profiles.firstWhere((p) => p.id == id).isActive;
    _profiles.removeWhere((p) => p.id == id);
    // If deleted profile was active, make first one active
    if (wasActive && _profiles.isNotEmpty) {
      _profiles[0] = _profiles[0].copyWith(isActive: true);
    }
    notifyListeners();
    await _save();
  }
}
