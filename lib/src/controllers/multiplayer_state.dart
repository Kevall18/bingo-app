import 'package:bingo_app/src/models/room_model.dart';

class MultiplayerState {
  final Room? room;
  final String? currentUserId;
  final bool isLoading;
  final String? error;
  final int timeRemaining;
  final Map<String, PlayerGameData>? savedGames;

  MultiplayerState({
    this.room,
    this.currentUserId,
    this.isLoading = false,
    this.error,
    this.timeRemaining = 10,
    this.savedGames,
  });

  MultiplayerState copyWith({
    Room? room,
    String? currentUserId,
    bool? isLoading,
    String? error,
    int? timeRemaining,
    Map<String, PlayerGameData>? savedGames,
  }) {
    return MultiplayerState(
      room: room ?? this.room,
      currentUserId: currentUserId ?? this.currentUserId,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      timeRemaining: timeRemaining ?? this.timeRemaining,
      savedGames: savedGames ?? this.savedGames,
    );
  }
}

class PlayerGameData {
  final String roomId;
  final List<List<int>> board;
  final List<List<bool>> markedCells;
  final DateTime lastActivity;

  PlayerGameData({
    required this.roomId,
    required this.board,
    required this.markedCells,
    required this.lastActivity,
  });

  Map<String, dynamic> toMap() {
    return {
      'roomId': roomId,
      'board': board.expand((row) => row).toList(),
      'markedCells': markedCells.expand((row) => row).toList(),
      'lastActivity': lastActivity.toIso8601String(),
    };
  }

  static PlayerGameData fromMap(Map<String, dynamic> map) {
    final flatBoard = List<int>.from(map['board'] ?? []);
    final flatMarked = List<bool>.from(map['markedCells'] ?? []);

    return PlayerGameData(
      roomId: map['roomId'] ?? '',
      board: List.generate(5, (row) => flatBoard.sublist(row * 5, (row + 1) * 5)),
      markedCells: List.generate(5, (row) => flatMarked.sublist(row * 5, (row + 1) * 5)),
      lastActivity: DateTime.parse(map['lastActivity'] ?? DateTime.now().toIso8601String()),
    );
  }
}