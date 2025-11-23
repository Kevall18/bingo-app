import 'package:cloud_firestore/cloud_firestore.dart';

// NEW: Round result tracking
class RoundResult {
  final int roundNumber;
  final String winnerId;
  final String winnerName;
  final DateTime timestamp;

  RoundResult({
    required this.roundNumber,
    required this.winnerId,
    required this.winnerName,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'roundNumber': roundNumber,
      'winnerId': winnerId,
      'winnerName': winnerName,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  static RoundResult fromMap(Map<String, dynamic> map) {
    return RoundResult(
      roundNumber: map['roundNumber'] ?? 0,
      winnerId: map['winnerId'] ?? '',
      winnerName: map['winnerName'] ?? '',
      timestamp: map['timestamp'] != null
          ? DateTime.parse(map['timestamp'])
          : DateTime.now(),
    );
  }
}

class Room {
  final String roomId;
  final String hostId;
  final String hostName;
  final int maxPlayers;
  final String gameRules;
  final bool isPrivate;
  final List<Player> players;
  final RoomStatus status;
  final Map<String, int> playerWins;
  final int currentRound;
  final int totalRounds;
  final int requiredWins;
  final String? currentPlayerId;
  final DateTime? gameStartedAt;
  final DateTime? currentTurnStartTime;
  final int? turnTimeLimit;
  final List<int> calledNumbers;
  final DateTime createdAt;
  final DateTime? completedAt;
  final List<RoundResult> roundHistory;
  final bool abandoned;

  Room({
    required this.roomId,
    required this.hostId,
    required this.hostName,
    required this.maxPlayers,
    required this.gameRules,
    required this.isPrivate,
    required this.players,
    required this.status,
    required this.playerWins,
    this.currentRound = 1,
    this.totalRounds = 3,
    this.requiredWins = 2,
    this.currentPlayerId,
    this.gameStartedAt,
    this.currentTurnStartTime,
    this.turnTimeLimit = 30,
    this.calledNumbers = const [],
    required this.createdAt,
    this.completedAt,
    this.roundHistory = const [],
    this.abandoned = false,
  });

  Room copyWith({
    String? roomId,
    String? hostId,
    String? hostName,
    int? maxPlayers,
    String? gameRules,
    bool? isPrivate,
    List<Player>? players,
    RoomStatus? status,
    Map<String, int>? playerWins,
    int? currentRound,
    int? totalRounds,
    int? requiredWins,
    String? currentPlayerId,
    DateTime? gameStartedAt,
    DateTime? currentTurnStartTime,
    int? turnTimeLimit,
    List<int>? calledNumbers,
    DateTime? createdAt,
    DateTime? completedAt,
    List<RoundResult>? roundHistory,
    bool? abandoned,
  }) {
    return Room(
      roomId: roomId ?? this.roomId,
      hostId: hostId ?? this.hostId,
      hostName: hostName ?? this.hostName,
      maxPlayers: maxPlayers ?? this.maxPlayers,
      gameRules: gameRules ?? this.gameRules,
      isPrivate: isPrivate ?? this.isPrivate,
      players: players ?? this.players,
      status: status ?? this.status,
      playerWins: playerWins ?? this.playerWins,
      currentRound: currentRound ?? this.currentRound,
      totalRounds: totalRounds ?? this.totalRounds,
      requiredWins: requiredWins ?? this.requiredWins,
      currentPlayerId: currentPlayerId ?? this.currentPlayerId,
      gameStartedAt: gameStartedAt ?? this.gameStartedAt,
      currentTurnStartTime: currentTurnStartTime ?? this.currentTurnStartTime,
      turnTimeLimit: turnTimeLimit ?? this.turnTimeLimit,
      calledNumbers: calledNumbers ?? this.calledNumbers,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      roundHistory: roundHistory ?? this.roundHistory,
      abandoned: abandoned ?? this.abandoned,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'roomId': roomId,
      'hostId': hostId,
      'hostName': hostName,
      'maxPlayers': maxPlayers,
      'gameRules': gameRules,
      'isPrivate': isPrivate,
      'players': players.map((p) => p.toFirestoreMap()).toList(),
      'status': status.toString().split('.').last,
      'playerWins': playerWins,
      'currentRound': currentRound,
      'totalRounds': totalRounds,
      'requiredWins': requiredWins,
      'currentPlayerId': currentPlayerId,
      'gameStartedAt': gameStartedAt,
      'currentTurnStartTime': currentTurnStartTime,
      'turnTimeLimit': turnTimeLimit,
      'calledNumbers': calledNumbers,
      'createdAt': createdAt,
      'completedAt': completedAt,
      'roundHistory': roundHistory.map((r) => r.toMap()).toList(),
      'abandoned': abandoned,
    };
  }

  static Room fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Room(
      roomId: data['roomId'] ?? '',
      hostId: data['hostId'] ?? '',
      hostName: data['hostName'] ?? '',
      maxPlayers: data['maxPlayers'] ?? 2,
      gameRules: data['gameRules'] ?? '',
      isPrivate: data['isPrivate'] ?? false,
      players: (data['players'] as List<dynamic>? ?? [])
          .map((p) => Player.fromFirestoreMap(p as Map<String, dynamic>))
          .toList(),
      status: RoomStatus.values.firstWhere(
            (e) => e.toString().split('.').last == data['status'],
        orElse: () => RoomStatus.waiting,
      ),
      playerWins: Map<String, int>.from(data['playerWins'] ?? {}),
      currentRound: data['currentRound'] ?? 1,
      totalRounds: data['totalRounds'] ?? 3,
      requiredWins: data['requiredWins'] ?? 2,
      currentPlayerId: data['currentPlayerId'],
      gameStartedAt: data['gameStartedAt']?.toDate(),
      currentTurnStartTime: data['currentTurnStartTime']?.toDate(),
      turnTimeLimit: data['turnTimeLimit'] ?? 30,
      calledNumbers: List<int>.from(data['calledNumbers'] ?? []),
      createdAt: data['createdAt']?.toDate() ?? DateTime.now(),
      completedAt: data['completedAt']?.toDate(),
      roundHistory: (data['roundHistory'] as List<dynamic>? ?? [])
          .map((r) => RoundResult.fromMap(r as Map<String, dynamic>))
          .toList(),
      abandoned: data['abandoned'] ?? false,
    );
  }
}

class Player {
  final String userId;
  final String userName;
  final List<List<int>> board;
  final List<List<bool>> markedCells;
  final PlayerStatus status;
  final bool hasFilledBoard;
  final DateTime joinedAt;

  Player({
    required this.userId,
    required this.userName,
    required this.board,
    required this.markedCells,
    required this.status,
    this.hasFilledBoard = false,
    required this.joinedAt,
  });

  Player copyWith({
    String? userId,
    String? userName,
    List<List<int>>? board,
    List<List<bool>>? markedCells,
    PlayerStatus? status,
    bool? hasFilledBoard,
    DateTime? joinedAt,
  }) {
    return Player(
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      board: board ?? this.board,
      markedCells: markedCells ?? this.markedCells,
      status: status ?? this.status,
      hasFilledBoard: hasFilledBoard ?? this.hasFilledBoard,
      joinedAt: joinedAt ?? this.joinedAt,
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'userId': userId,
      'userName': userName,
      'board': _flattenBoard(board),
      'markedCells': _flattenMarkedCells(markedCells),
      'status': status.toString().split('.').last,
      'hasFilledBoard': hasFilledBoard,
      'joinedAt': joinedAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toMap() {
    return toFirestoreMap();
  }

  static Player fromFirestoreMap(Map<String, dynamic> map) {
    return Player(
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? '',
      board: _unflattenBoard(List<int>.from(map['board'] ?? [])),
      markedCells: _unflattenMarkedCells(List<bool>.from(map['markedCells'] ?? [])),
      status: PlayerStatus.values.firstWhere(
            (e) => e.toString().split('.').last == map['status'],
        orElse: () => PlayerStatus.waiting,
      ),
      hasFilledBoard: map['hasFilledBoard'] ?? false,
      joinedAt: DateTime.parse(map['joinedAt'] ?? DateTime.now().toIso8601String()),
    );
  }

  static Player fromMap(Map<String, dynamic> map) {
    return fromFirestoreMap(map);
  }

  static List<int> _flattenBoard(List<List<int>> board) {
    return board.expand((row) => row).toList();
  }

  static List<bool> _flattenMarkedCells(List<List<bool>> markedCells) {
    return markedCells.expand((row) => row).toList();
  }

  static List<List<int>> _unflattenBoard(List<int> flatBoard) {
    if (flatBoard.length != 25) {
      return List.generate(5, (_) => List.filled(5, 0));
    }
    return List.generate(5, (row) {
      return flatBoard.sublist(row * 5, (row + 1) * 5);
    });
  }

  static List<List<bool>> _unflattenMarkedCells(List<bool> flatMarkedCells) {
    if (flatMarkedCells.length != 25) {
      return List.generate(5, (_) => List.filled(5, false));
    }
    return List.generate(5, (row) {
      return flatMarkedCells.sublist(row * 5, (row + 1) * 5);
    });
  }
}

enum RoomStatus {
  waiting,
  fillBoard,
  playing,
  roundComplete,
  gameComplete,
}

enum PlayerStatus {
  waiting,
  ready,
  playing,
  disconnected,
}