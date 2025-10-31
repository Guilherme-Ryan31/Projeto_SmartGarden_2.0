import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class SessionManager {
  static const String _keyLoggedIn = 'isLoggedIn';
  static const String _keyUserData = 'userData';

  static Future<void> setLoggedIn(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLoggedIn, value);
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyLoggedIn) ?? false;
  }

  // Save user data
  static Future<void> saveUserData(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    final userMap = user.toMap();
    final userJson = jsonEncode(userMap);
    await prefs.setString(_keyUserData, userJson);
    await setLoggedIn(true);
  }

  // Get user data
  static Future<UserModel?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_keyUserData);

    if (userJson == null) return null;

    try {
      final userMap = jsonDecode(userJson) as Map<String, dynamic>;
      return UserModel.fromMap(userMap);
    } catch (e) {
      return null;
    }
  }

  // Update user data
  static Future<void> updateUserData(UserModel user) async {
    await saveUserData(user);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    // Only remove logged in flag, keep user data for future logins
    await prefs.remove(_keyLoggedIn);
    // Note: We intentionally do NOT remove _keyUserData
    // This allows users to login again without re-entering their name
  }
}
