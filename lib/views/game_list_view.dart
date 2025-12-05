import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../providers/auth_provider.dart';
import '../providers/games_provider.dart';
import 'new_game_view.dart';
import 'game_view.dart';

class GameListView extends StatefulWidget {
  const GameListView({super.key});

  @override
  State<GameListView> createState() => _GameListViewState();
}

class _GameListViewState extends State<GameListView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<GamesProvider>().refresh());
  }

  Future<void> _goToNewGame(String? aiType) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NewGameView(aiType: aiType)),
    );
    if (!mounted) return;
    await context.read<GamesProvider>().refresh();
  }

  Future<void> _goToGame(int gameId) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GameView(gameId: gameId)),
    );
    if (!mounted) return;
    await context.read<GamesProvider>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    final gamesProv = context.watch<GamesProvider>();
    final auth = context.watch<AuthProvider>();
    final games = gamesProv.games;

    return Scaffold(
      appBar: AppBar(
        title: Text('Games (${auth.username ?? ''})'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: gamesProv.isLoading ? null : () => gamesProv.refresh(),
            icon: const Icon(Icons.refresh),
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              switch (value) {
                case 'new_human':
                  await _goToNewGame(null);
                  break;
                case 'new_ai_random':
                  await _goToNewGame('random');
                  break;
                case 'new_ai_perfect':
                  await _goToNewGame('perfect');
                  break;
                case 'new_ai_oneship':
                  await _goToNewGame('oneship');
                  break;
                case 'toggle':
                  gamesProv.toggleShowCompleted();
                  break;
                case 'logout':
                  await auth.logout();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'new_human',
                child: Text('Start new game (Human)'),
              ),
              const PopupMenuItem(
                value: 'new_ai_random',
                child: Text('Start new game (AI - random)'),
              ),
              const PopupMenuItem(
                value: 'new_ai_perfect',
                child: Text('Start new game (AI - perfect)'),
              ),
              const PopupMenuItem(
                value: 'new_ai_oneship',
                child: Text('Start new game (AI - oneship)'),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'toggle',
                child: Text(
                  gamesProv.showCompleted
                      ? 'Show active games'
                      : 'Show completed games',
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Text('Log out'),
              ),
            ],
          ),
        ],
      ),
      body: _buildBody(context, gamesProv, games),
    );
  }

  Widget _buildBody(
      BuildContext context, GamesProvider prov, List<Game> games) {
    if (prov.isLoading && games.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (prov.error != null && games.isEmpty) {
      return Center(child: Text(prov.error!));
    }

    if (games.isEmpty) {
      return Center(
        child: Text(
          prov.showCompleted
              ? 'No completed games.'
              : 'No active games. Use the menu (⋯) to start one.',
        ),
      );
    }

    return ListView.separated(
      itemCount: games.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final g = games[i];

        final canDelete = g.isMatchmaking || g.isActive;

        return Dismissible(
          key: ValueKey('game-${g.id}'),
          direction:
              canDelete ? DismissDirection.endToStart : DismissDirection.none,
          background: Container(
            color: Colors.red,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: const Icon(Icons.delete, color: Colors.white),
          ),
          confirmDismiss: canDelete
              ? (_) async {
                  return await showDialog<bool>(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Delete game?'),
                          content: const Text(
                              'This will cancel/forfeit the game on the server.'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('No'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Yes'),
                            ),
                          ],
                        ),
                      ) ??
                      false;
                }
              : null,
          onDismissed: (_) => prov.deleteGame(g.id),
          child: ListTile(
            title: Text('Game #${g.id}'),
            subtitle: Text(_playersLine(g)),
            trailing: Text(_statusLabel(g)),
            onTap: () => _goToGame(g.id),
          ),
        );
      },
    );
  }

  String _playersLine(Game g) {
    final p1 = g.player1.isEmpty ? '???' : g.player1;
    final p2 = g.player2.isEmpty ? '???' : g.player2;
    if (g.isMatchmaking) return 'Waiting for opponent...';
    return '$p1 vs $p2';
  }

  String _statusLabel(Game g) {
    if (g.isMatchmaking) return 'matchmaking';
    if (g.isActive) return g.isMyTurn ? "your turn" : "opponent's turn";
    if (g.isWonByPlayer1) return g.position == 1 ? 'won' : 'lost';
    if (g.isWonByPlayer2) return g.position == 2 ? 'won' : 'lost';
    return 'unknown';
  }
}
