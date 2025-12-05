import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/games_provider.dart';

class NewGameView extends StatefulWidget {
  final String? aiType; // null => human matchmaking
  const NewGameView({super.key, required this.aiType});

  @override
  State<NewGameView> createState() => _NewGameViewState();
}

class _NewGameViewState extends State<NewGameView> {
  static const _rows = ['A', 'B', 'C', 'D', 'E'];
  static const _cols = [1, 2, 3, 4, 5];

  final Set<String> _ships = {};
  bool _submitting = false;

  void _toggleShip(String coord) {
    setState(() {
      if (_ships.contains(coord)) {
        _ships.remove(coord);
      } else {
        if (_ships.length < 5) _ships.add(coord);
      }
    });
  }

  Future<void> _startGame() async {
    if (_ships.length != 5) return;

    setState(() => _submitting = true);
    final games = context.read<GamesProvider>();

    try {
      final id = await games.createGame(_ships.toList(), aiType: widget.aiType);
      await games.refresh();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(id == null ? 'Game created.' : 'Game #$id created.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.aiType == null
        ? 'New Game (Human)'
        : 'New Game (AI: ${widget.aiType})';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              'Place 5 ships (${_ships.length}/5)\nTap to add/remove (max 5).',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: _buildBoard(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed:
                    (_ships.length == 5 && !_submitting) ? _startGame : null,
                child: _submitting
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Start Game'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBoard() {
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
                  final hasShip = _ships.contains(coord);

                  return SizedBox(
                    width: cell,
                    height: cell,
                    child: InkWell(
                      onTap: () => _toggleShip(coord),
                      child: Container(
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          border: Border.all(),
                          color: hasShip ? Colors.blueGrey : null,
                        ),
                        child: hasShip
                            ? const Center(child: Icon(Icons.directions_boat))
                            : null,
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
