class Game {
  final int id;
  final String player1;
  final String player2;
  final int position;
  final int status;
  final int turn;

  final List<String> ships;
  final List<String> wrecks;
  final List<String> shots;
  final List<String> sunk;

  Game({
    required this.id,
    required this.player1,
    required this.player2,
    required this.position,
    required this.status,
    required this.turn,
    this.ships = const [],
    this.wrecks = const [],
    this.shots = const [],
    this.sunk = const [],
  });

  factory Game.fromJson(Map<String, dynamic> json) {
    List<String> _list(String key) {
      final v = json[key];
      if (v is List) return v.map((e) => e.toString()).toList();
      return const [];
    }

    return Game(
      id: (json['id'] as num).toInt(),
      player1: (json['player1'] ?? '').toString(),
      player2: (json['player2'] ?? '').toString(),
      position: (json['position'] as num).toInt(),
      status: (json['status'] as num).toInt(),
      turn: ((json['turn'] ?? 0) as num).toInt(),
      ships: _list('ships'),
      wrecks: _list('wrecks'),
      shots: _list('shots'),
      sunk: _list('sunk'),
    );
  }

  bool get isMatchmaking => status == 0;
  bool get isWonByPlayer1 => status == 1;
  bool get isWonByPlayer2 => status == 2;
  bool get isActive => status == 3;

  bool get isMyTurn => isActive && turn == position;
  bool get isCompleted => isWonByPlayer1 || isWonByPlayer2;

  String get statusLabel {
    if (isMatchmaking) return 'matchmaking';
    if (isActive) return isMyTurn ? "your turn" : "opponent's turn";
    if (isWonByPlayer1) return position == 1 ? 'won' : 'lost';
    if (isWonByPlayer2) return position == 2 ? 'won' : 'lost';
    return 'unknown';
  }
}
