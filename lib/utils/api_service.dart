import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/game.dart';

class ApiUnauthorized implements Exception {
  final String message;
  ApiUnauthorized([this.message = 'Unauthorized']);
  @override
  String toString() => message;
}

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);
  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiService {
  static const String baseUrl = 'https://battleships-app.onrender.com';

  Future<Map<String, dynamic>> login(String username, String password) async {
    return _postJson('/login', {'username': username, 'password': password});
  }

  Future<Map<String, dynamic>> register(
    String username,
    String password,
  ) async {
    return _postJson('/register', {'username': username, 'password': password});
  }

  Future<List<Game>> getGames(String token) async {
    final r = await http.get(
      Uri.parse('$baseUrl/games'),
      headers: _authHeaders(token),
    );

    if (r.statusCode == 401) throw ApiUnauthorized();
    if (r.statusCode != 200) _throwApi(r);

    final decoded = jsonDecode(r.body) as Map<String, dynamic>;
    final list = decoded['games'];
    if (list is! List) return const [];
    return list.map((e) => Game.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Game> getGameDetails(String token, int gameId) async {
    final r = await http.get(
      Uri.parse('$baseUrl/games/$gameId'),
      headers: _authHeaders(token),
    );

    if (r.statusCode == 401) throw ApiUnauthorized();
    if (r.statusCode != 200) _throwApi(r);

    return Game.fromJson(jsonDecode(r.body) as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> createGame(
    String token,
    List<String> ships, {
    String? aiType, // random | perfect | oneship
  }) async {
    final body = <String, dynamic>{'ships': ships};
    if (aiType != null && aiType.isNotEmpty) body['ai'] = aiType;

    final r = await http.post(
      Uri.parse('$baseUrl/games'),
      headers: _authHeaders(token, json: true),
      body: jsonEncode(body),
    );

    if (r.statusCode == 401) throw ApiUnauthorized();
    if (r.statusCode != 200) _throwApi(r);

    return jsonDecode(r.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> playShot(
    String token,
    int gameId,
    String shot,
  ) async {
    final r = await http.put(
      Uri.parse('$baseUrl/games/$gameId'),
      headers: _authHeaders(token, json: true),
      body: jsonEncode({'shot': shot}),
    );

    if (r.statusCode == 401) throw ApiUnauthorized();
    if (r.statusCode != 200) _throwApi(r);

    return jsonDecode(r.body) as Map<String, dynamic>;
  }

  Future<void> deleteGame(String token, int gameId) async {
    final r = await http.delete(
      Uri.parse('$baseUrl/games/$gameId'),
      headers: _authHeaders(token),
    );

    if (r.statusCode == 401) throw ApiUnauthorized();
    if (r.statusCode != 200) _throwApi(r);
  }

  // ---------- helpers ----------

  Map<String, String> _authHeaders(String token, {bool json = false}) => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
    if (json) 'Content-Type': 'application/json',
  };

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    final r = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );

    if (r.statusCode != 200) _throwApi(r);

    final decoded = jsonDecode(r.body);
    if (decoded is! Map<String, dynamic>) {
      throw ApiException(r.statusCode, 'Unexpected server response');
    }
    return decoded;
  }

  Never _throwApi(http.Response r) {
    String msg = 'Request failed';
    try {
      final decoded = jsonDecode(r.body);
      if (decoded is Map && decoded['message'] != null) {
        msg = decoded['message'].toString();
      }
    } catch (_) {}
    throw ApiException(r.statusCode, msg);
  }
}
