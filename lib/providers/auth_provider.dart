import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/api_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService api;

  static const String _kUsername = 'bs_username';
  static const String _kToken = 'bs_token';
  static const String _kTokenSavedAtMs = 'bs_token_saved_at_ms';

  String? _username;
  String? _token;
  DateTime? _tokenSavedAt;

  bool _isLoading = true;

  AuthProvider({required this.api}) {
    _restoreSession();
  }

  bool get isLoading => _isLoading;
  String? get username => _username;
  String? get token => _token;

  bool get isTokenExpired {
    if (_token == null || _tokenSavedAt == null) return true;
    return DateTime.now().isAfter(_tokenSavedAt!.add(const Duration(hours: 1)));
  }

  bool get isLoggedIn => _token != null && !isTokenExpired;

  Future<void> _restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUsername = prefs.getString(_kUsername);
      final savedToken = prefs.getString(_kToken);
      final savedAtMs = prefs.getInt(_kTokenSavedAtMs);

      if (savedUsername != null && savedToken != null && savedAtMs != null) {
        _username = savedUsername;
        _token = savedToken;
        _tokenSavedAt = DateTime.fromMillisecondsSinceEpoch(savedAtMs);

        if (isTokenExpired) {
          await logout();
        }
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    final res = await api.login(username, password);
    await _saveToken(username, res);
  }

  Future<void> register({
    required String username,
    required String password,
  }) async {
    final res = await api.register(username, password);
    await _saveToken(username, res);
  }

  Future<void> _saveToken(String username, Map<String, dynamic> res) async {
    final token = res['access_token']?.toString();
    if (token == null || token.isEmpty) {
      throw AuthException('No token returned by server');
    }

    _username = username;
    _token = token;
    _tokenSavedAt = DateTime.now();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUsername, _username!);
    await prefs.setString(_kToken, _token!);
    await prefs.setInt(_kTokenSavedAtMs, _tokenSavedAt!.millisecondsSinceEpoch);

    notifyListeners();
  }

  Future<void> logout() async {
    _username = null;
    _token = null;
    _tokenSavedAt = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kUsername);
    await prefs.remove(_kToken);
    await prefs.remove(_kTokenSavedAtMs);

    notifyListeners();
  }

  Future<void> handleUnauthorized() async {
    await logout();
  }
}

class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => message;
}
