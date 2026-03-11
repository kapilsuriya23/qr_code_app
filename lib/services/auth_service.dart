import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyUserEmail = 'user_email';
  static const String _keyUserName = 'user_name';

  // ── Simulated user store (replace with real backend/Firebase) ─────────────
  static final Map<String, Map<String, String>> _users = {};

  // Register a new user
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
    if (_users.containsKey(email.toLowerCase())) {
      return 'Account already exists.';
    }

    _users[email.toLowerCase()] = {'name': name.trim(), 'password': password};

    await _persistSession(email: email.toLowerCase(), name: name.trim());
    return null; // null = success
  }

  // Login existing user
  static Future<String?> login({
    required String email,
    required String password,
  }) async {
    final user = _users[email.toLowerCase()];
    if (user == null) return 'No account found with this email.';
    if (user['password'] != password) return 'Incorrect password.';

    await _persistSession(email: email.toLowerCase(), name: user['name']!);
    return null; // null = success
  }

  // Logout
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyUserEmail);
    await prefs.remove(_keyUserName);
  }

  // Check login status
  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsLoggedIn) ?? false;
  }

  // Get logged-in user's name
  static Future<String> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserName) ?? 'User';
  }

  // Get logged-in user's email
  static Future<String> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserEmail) ?? '';
  }

  static Future<void> _persistSession({
    required String email,
    required String name,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsLoggedIn, true);
    await prefs.setString(_keyUserEmail, email);
    await prefs.setString(_keyUserName, name);
  }
}
