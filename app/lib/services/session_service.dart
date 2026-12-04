import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

class SavedSession {
  final CustomerUser? customer;
  final Karigar? karigar;
  final bool isUrdu;

  const SavedSession({this.customer, this.karigar, this.isUrdu = false});
}

class SessionService {
  static const _keyRole = 'ustaad_session_role';
  static const _keyUserJson = 'ustaad_session_user_json';
  static const _keyIsUrdu = 'ustaad_is_urdu';

  Future<void> saveCustomer(CustomerUser c) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyRole, 'customer');
    await prefs.setString(_keyUserJson, jsonEncode(c.toJson()));
  }

  Future<void> saveKarigar(Karigar k) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyRole, 'karigar');
    await prefs.setString(_keyUserJson, jsonEncode(k.toJson()));
  }

  Future<void> saveLanguage(bool isUrdu) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsUrdu, isUrdu);
  }

  Future<SavedSession> load() async {
    final prefs = await SharedPreferences.getInstance();
    final isUrdu = prefs.getBool(_keyIsUrdu) ?? false;
    final role = prefs.getString(_keyRole);
    final raw = prefs.getString(_keyUserJson);
    if (role == null || raw == null) {
      return SavedSession(isUrdu: isUrdu);
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      if (role == 'customer') {
        return SavedSession(customer: CustomerUser.fromJson(map), isUrdu: isUrdu);
      }
      if (role == 'karigar') {
        return SavedSession(karigar: Karigar.fromJson(map), isUrdu: isUrdu);
      }
    } catch (_) {}
    return SavedSession(isUrdu: isUrdu);
  }

  Future<void> clearAuth() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyRole);
    await prefs.remove(_keyUserJson);
  }
}
