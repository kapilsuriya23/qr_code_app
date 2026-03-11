import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyUserEmail = 'user_email';
  static const String _keyUserName = 'user_name';
  static const String _keyUsersStore =
      'users_store'; // persisted user credentials

  // ── Register a new user ───────────────────────────────
  static Future<String?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (name.trim().isEmpty) return 'Name cannot be empty.';
    if (!email.contains('@') || !email.contains('.')) {
      return 'Enter a valid email.';
    }

    if (password.length < 6) return 'Password must be at least 6 characters.';

    final prefs = await SharedPreferences.getInstance();
    final users = _loadUsers(prefs);

    if (users.containsKey(email.toLowerCase())) {
      return 'Account already exists.';
    }

    // Persist new user credentials
    users[email.toLowerCase()] = {'name': name.trim(), 'password': password};
    await prefs.setString(_keyUsersStore, jsonEncode(users));

    // Do NOT start a session — user must log in after registering
    return null;
  }

  // ── Login ─────────────────────────────────────────────
  static Future<String?> login({
    required String email,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final users = _loadUsers(prefs);

    final user = users[email.toLowerCase()];
    if (user == null) return 'No account found with this email.';
    if (user['password'] != password) return 'Incorrect password.';

    await _persistSession(
      prefs: prefs,
      email: email.toLowerCase(),
      name: user['name']!,
    );
    return null;
  }

  // ── Logout ────────────────────────────────────────────
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyUserEmail);
    await prefs.remove(_keyUserName);
  }

  // ── Session checks ────────────────────────────────────
  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsLoggedIn) ?? false;
  }

  static Future<String> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserName) ?? 'User';
  }

  static Future<String> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserEmail) ?? '';
  }

  // ── Internal helpers ──────────────────────────────────
  static Map<String, Map<String, String>> _loadUsers(SharedPreferences prefs) {
    final raw = prefs.getString(_keyUsersStore);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) => MapEntry(k, Map<String, String>.from(v as Map)),
      );
    } catch (_) {
      return {};
    }
  }

  static Future<void> _persistSession({
    required SharedPreferences prefs,
    required String email,
    required String name,
  }) async {
    await prefs.setBool(_keyIsLoggedIn, true);
    await prefs.setString(_keyUserEmail, email);
    await prefs.setString(_keyUserName, name);
  }
}
