import 'package:shared_preferences/shared_preferences.dart';
import '../models/qr_model.dart';
import 'auth_service.dart';

class HistoryService {
  // Each user gets their own key: "history_<email>"
  static String _keyFor(String email) => 'history_${email.toLowerCase()}';

  // ── Add a new QR entry for the logged-in user ─────────
  static Future<void> addHistory(String data) async {
    final email = await AuthService.getUserEmail();
    if (email.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final key = _keyFor(email);

    // Load existing list
    final List<QrModel> items = await _loadForEmail(email, prefs);

    // Prepend new item (newest first)
    items.insert(0, QrModel(data: data, createdAt: DateTime.now()));

    // Save back
    await prefs.setString(key, QrModel.encodeList(items));
  }

  // ── Get all history for the logged-in user ────────────
  static Future<List<QrModel>> getHistory() async {
    final email = await AuthService.getUserEmail();
    if (email.isEmpty) return [];
    return _loadForEmail(email, await SharedPreferences.getInstance());
  }

  // ── Delete a single item by index ─────────────────────
  static Future<void> deleteAt(int index) async {
    final email = await AuthService.getUserEmail();
    if (email.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final items = await _loadForEmail(email, prefs);

    if (index < 0 || index >= items.length) return;
    items.removeAt(index);

    await prefs.setString(_keyFor(email), QrModel.encodeList(items));
  }

  // ── Clear all history for the logged-in user ──────────
  static Future<void> clearAll() async {
    final email = await AuthService.getUserEmail();
    if (email.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyFor(email));
  }

  // ── Internal loader ───────────────────────────────────
  static Future<List<QrModel>> _loadForEmail(
    String email,
    SharedPreferences prefs,
  ) async {
    final raw = prefs.getString(_keyFor(email));
    if (raw == null || raw.isEmpty) return [];
    try {
      return QrModel.decodeList(raw);
    } catch (_) {
      return [];
    }
  }
}
