import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../providers/auth_provider.dart';
import '../utils/api_service.dart';

class GameView extends StatefulWidget {
  final int gameId;
  const GameView({super.key, required this.gameId});

  @override
  State<GameView> createState() => _GameViewState();
}

class _GameViewState extends State<GameView> {
  static const _rows = ['A', 'B', 'C', 'D', 'E'];
  static const _cols = [1, 2, 3, 4, 5];

  Game? _game;
  bool _loading = true;
  bool _submittingShot = false;
  String? _selectedShot;

  @override
  void initState() {
    super.initState();
    Future.microtask(_fetch);
  }

  Future<void> _fetch() async {
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;

    setState(() => _loading = true);

    try {
      final g = await auth.api.getGameDetails(token, widget.gameId);
      if (!mounted) return;
      setState(() {
        _game = g;
        _loading = false;
      });
    } on ApiUnauthorized {
      await auth.handleUnauthorized();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  bool _canSelectShot(Game g, String coord) {
    if (!g.isMyTurn) return false;
    if (g.shots.contains(coord) || g.sunk.contains(coord)) return false;
    return true;
  }

  Future<void> _submitShot() async {
    final g = _game;
    final shot = _selectedShot;
    if (g == null || shot == null) return;

    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;

    if (!g.isMyTurn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Not your turn.")),
      );
      return;
    }
    if (g.shots.contains(shot) || g.sunk.contains(shot)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("You've already shot there.")),
      );
      return;
    }

    setState(() => _submittingShot = true);

    try {
      final res = await auth.api.playShot(token, widget.gameId, shot);

      final sunkShip = res['sunk_ship'] == true;
      final won = res['won'] == true;

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            won ? 'You won!' : (sunkShip ? 'Hit!' : 'Miss!'),
          ),
        ),
      );

      _selectedShot = null;
      await _fetch(); // important: AI may immediately play back
    } on ApiUnauthorized {
      await auth.handleUnauthorized();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _submittingShot = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = _game;

    return Scaffold(
      appBar: AppBar(
        title: Text('Game #${widget.gameId}'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _fetch,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (g == null)
              ? const Center(child: Text('Game not found.'))
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _header(g),
                      const SizedBox(height: 12),
                      Expanded(
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: _buildBoard(g),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: (g.isMyTurn &&
                                  _selectedShot != null &&
                                  !_submittingShot)
                              ? _submitShot
                              : null,
                          child: _submittingShot
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(
                                  g.isMyTurn
                                      ? (_selectedShot == null
                                          ? 'Select a tile'
                                          : 'Fire at $_selectedShot')
                                      : "Opponent's turn",
                                ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _legend(),
                    ],
                  ),
                ),
    );
  }

  Widget _header(Game g) {
    final p1 = g.player1.isEmpty ? '???' : g.player1;
    final p2 = g.player2.isEmpty ? '???' : g.player2;

    String statusText;
    if (g.isMatchmaking) {
      statusText = 'Matchmaking (waiting for opponent)';
    } else if (g.isActive) {
      statusText = g.isMyTurn ? "Your turn" : "Opponent's turn";
    } else if (g.isWonByPlayer1) {
      statusText = g.position == 1 ? 'You won' : 'You lost';
    } else if (g.isWonByPlayer2) {
      statusText = g.position == 2 ? 'You won' : 'You lost';
    } else {
      statusText = 'Unknown';
    }

    return Column(
      children: [
        Text('$p1 vs $p2', style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 4),
        Text(statusText),
      ],
    );
  }

  Widget _legend() {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: const [
        _LegendDot(label: 'Ship', color: Colors.blueGrey),
        _LegendDot(label: 'Wreck', color: Colors.redAccent),
        _LegendDot(label: 'Miss', color: Colors.black26),
        _LegendDot(label: 'Hit', color: Colors.green),
        _LegendDot(label: 'Selected', color: Colors.amber),
      ],
    );
  }

  Widget _buildBoard(Game g) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest.shortestSide;
        final cell = size / 6;

        return SizedBox(
          width: size,
          height: size,
          child: Column(
            children: List.generate(6, (r) {
              return Row(
                children: List.generate(6, (c) {
                  if (r == 0 && c == 0) {
                    return SizedBox(width: cell, height: cell);
                  }
                  if (r == 0 && c > 0) {
                    return SizedBox(
                      width: cell,
                      height: cell,
                      child: Center(child: Text('${_cols[c - 1]}')),
                    );
                  }
                  if (c == 0 && r > 0) {
                    return SizedBox(
                      width: cell,
                      height: cell,
                      child: Center(child: Text(_rows[r - 1])),
                    );
                  }

                  final coord = '${_rows[r - 1]}${_cols[c - 1]}';

                  final hasShip = g.ships.contains(coord);
                  final wreck = g.wrecks.contains(coord);
                  final miss = g.shots.contains(coord);
                  final hit = g.sunk.contains(coord);
                  final selected = _selectedShot == coord;

                  Color? fill;
                  IconData? icon;

                  if (selected) {
                    fill = Colors.amber;
                  } else if (wreck) {
                    fill = Colors.redAccent;
                    icon = Icons.close;
                  } else if (hit) {
                    fill = Colors.green;
                    icon = Icons.gps_fixed;
                  } else if (miss) {
                    fill = Colors.black26;
                    icon = Icons.circle_outlined;
                  } else if (hasShip) {
                    fill = Colors.blueGrey;
                    icon = Icons.directions_boat;
                  }

                  final canTap = _canSelectShot(g, coord);

                  return SizedBox(
                    width: cell,
                    height: cell,
                    child: InkWell(
                      onTap: canTap
                          ? () => setState(() => _selectedShot = coord)
                          : null,
                      child: Container(
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          border: Border.all(),
                          color: fill,
                        ),
                        child: icon == null
                            ? null
                            : Center(child: Icon(icon, size: 18)),
                      ),
                    ),
                  );
                }),
              );
            }),
          ),
        );
      },
    );
  }
}

class _LegendDot extends StatelessWidget {
  final String label;
  final Color color;
  const _LegendDot({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label),
      ],
    );
  }
}
