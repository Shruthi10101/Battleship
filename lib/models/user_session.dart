import 'package:shared_preferences/shared_preferences.dart';

class UserSession {
  final String username;
  final String token;
  final DateTime savedAt;

  UserSession({
    required this.username,
    required this.token,
    required this.savedAt,
  });

  bool get isExpired =>
      DateTime.now().isAfter(savedAt.add(const Duration(hours: 1)));

  // shared_preferences keys
  static const _kUsername = 'bs_username';
  static const _kToken = 'bs_token';
  static const _kSavedAtMs = 'bs_token_saved_at_ms';

  static Future<UserSession?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString(_kUsername);
    final token = prefs.getString(_kToken);
    final savedAtMs = prefs.getInt(_kSavedAtMs);

    if (username == null || token == null || savedAtMs == null) return null;

    return UserSession(
      username: username,
      token: token,
      savedAt: DateTime.fromMillisecondsSinceEpoch(savedAtMs),
    );
  }

  static Future<void> save(String username, String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUsername, username);
    await prefs.setString(_kToken, token);
    await prefs.setInt(_kSavedAtMs, DateTime.now().millisecondsSinceEpoch);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kUsername);
    await prefs.remove(_kToken);
    await prefs.remove(_kSavedAtMs);
  }
}
