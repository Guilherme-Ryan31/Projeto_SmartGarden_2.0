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

  // Simple hash function para senha (em produção, use crypto com salt)
  static String _hashPassword(String password) {
    // Hash simples - em produção use bcrypt ou argon2
    return password.hashCode.toString();
  }

  // Save user data with password
  static Future<void> saveUserDataWithPassword(UserModel user, String password) async {
    final hashedPassword = _hashPassword(password);
    final userWithHash = user.copyWith(passwordHash: hashedPassword);

    final prefs = await SharedPreferences.getInstance();
    final userMap = userWithHash.toMap();
    final userJson = jsonEncode(userMap);
    await prefs.setString(_keyUserData, userJson);
    await setLoggedIn(true);
  }

  // Save user data
  static Future<void> saveUserData(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    final userMap = user.toMap();
    final userJson = jsonEncode(userMap);
    await prefs.setString(_keyUserData, userJson);
    await setLoggedIn(true);
  }

  // Validate password
  static Future<bool> validatePassword(String email, String password) async {
    final user = await getUserData();
    if (user == null) return false;
    if (user.email.toLowerCase() != email.toLowerCase()) return false;
    if (user.passwordHash == null) return false;

    final hashedInput = _hashPassword(password);
    return user.passwordHash == hashedInput;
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
