import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/user_profile.dart';

class ProfileLocalDataSource {
  static const String cacheKey = 'stocktech_user_profile_v1';

  const ProfileLocalDataSource();

  Future<UserProfileData?> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(cacheKey);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return UserProfileData.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      // Ignore corrupt cache and fall back to defaults.
    }
    return null;
  }

  Future<void> saveProfile(UserProfileData profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(cacheKey, jsonEncode(profile.toJson()));
  }

  Future<void> clearProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(cacheKey);
  }
}
