import 'package:flutter/foundation.dart';

import '../models/game.dart';
import '../providers/auth_provider.dart';
import '../utils/api_service.dart';

class GamesProvider extends ChangeNotifier {
  final ApiService api;
  final AuthProvider auth;

  GamesProvider({required this.api, required this.auth});

  bool _loading = false;
  String? _error;

  List<Game> _allGames = const [];
  bool _showCompleted = false;

  bool get isLoading => _loading;
  String? get error => _error;

  bool get showCompleted => _showCompleted;

  List<Game> get games {
    final filtered = _showCompleted
        ? _allGames.where((g) => g.isCompleted).toList()
        : _allGames.where((g) => !g.isCompleted).toList();

    filtered.sort((a, b) => b.id.compareTo(a.id));
    return filtered;
  }

  void toggleShowCompleted() {
    _showCompleted = !_showCompleted;
    notifyListeners();
  }

  Future<void> refresh() async {
    final token = auth.token;
    if (token == null) return;

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _allGames = await api.getGames(token);
    } on ApiUnauthorized {
      await auth.handleUnauthorized();
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> deleteGame(int gameId) async {
    final token = auth.token;
    if (token == null) return;

    try {
      await api.deleteGame(token, gameId);
      _allGames = _allGames.where((g) => g.id != gameId).toList();
      notifyListeners();
    } on ApiUnauthorized {
      await auth.handleUnauthorized();
    }
  }

  Future<int?> createGame(List<String> ships, {String? aiType}) async {
    final token = auth.token;
    if (token == null) return null;

    try {
      final res = await api.createGame(token, ships, aiType: aiType);
      final id = res['id'];
      if (id is int) return id;
      if (id is num) return id.toInt();
      return null;
    } on ApiUnauthorized {
      await auth.handleUnauthorized();
      return null;
    }
  }
}
