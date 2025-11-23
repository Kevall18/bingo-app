import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:riverpod/legacy.dart';
import 'package:bingo_app/src/models/room_model.dart';
import 'package:bingo_app/src/utils/multiplayer_utils.dart';
import 'multiplayer_state.dart';

final multiplayerControllerProvider =
StateNotifierProvider<MultiplayerController, MultiplayerState>((ref) {
  return MultiplayerController();
});

class MultiplayerController extends StateNotifier<MultiplayerState> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  StreamSubscription? _roomSubscription;
  Timer? _turnTimer;
  bool _isListening = false;

  static const int TURN_DURATION = 10;

  MultiplayerController() : super(MultiplayerState()) {
    _initCurrentUser();
    _loadSavedGames();
  }

  Future<void> _initCurrentUser() async {
    final user = _auth.currentUser;
    if (user != null) {
      state = state.copyWith(currentUserId: user.uid);
    }
  }

  Future<void> _loadSavedGames() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;
      final doc = await _firestore.collection('user_game_states').doc(user.uid).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        final savedGames = <String, PlayerGameData>{};
        data.forEach((key, value) {
          if (value is Map<String, dynamic>) {
            savedGames[key] = PlayerGameData.fromMap(value);
          }
        });
        state = state.copyWith(savedGames: savedGames);
      }
    } catch (e) {
      print('Error loading saved games: $e');
    }
  }

  Future<void> _saveGameState(String roomId) async {
    try {
      final user = _auth.currentUser;
      if (user == null || state.room == null) return;
      final player = state.room!.players.firstWhere(
              (p) => p.userId == user.uid,
          orElse: () => state.room!.players.first
      );
      final gameData = PlayerGameData(
        roomId: roomId,
        board: player.board,
        markedCells: player.markedCells,
        lastActivity: DateTime.now(),
      );
      await _firestore.collection('user_game_states').doc(user.uid).set({
        roomId: gameData.toMap(),
      }, SetOptions(merge: true));
    } catch (e) {
      print('Error saving game state: $e');
    }
  }

  Future<bool> reconnectToGame(String roomId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;
      final roomDoc = await _firestore.collection('rooms').doc(roomId).get();
      if (!roomDoc.exists) return false;
      final room = Room.fromFirestore(roomDoc);
      if (!room.players.any((p) => p.userId == user.uid)) {
        return false;
      }
      listenToRoom(roomId);
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<String?> createRoom({
    required int maxPlayers,
    required String gameRules,
    required bool isPrivate,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final roomId = generateRoomCode();
      final requiredWins = parseRequiredWins(gameRules);

      final hostPlayer = Player(
        userId: user.uid,
        userName: user.displayName ?? 'Player',
        board: List.generate(5, (_) => List.filled(5, 0)),
        markedCells: List.generate(5, (_) => List.filled(5, false)),
        status: PlayerStatus.waiting,
        joinedAt: DateTime.now(),
      );
      final room = Room(
        roomId: roomId,
        hostId: user.uid,
        hostName: user.displayName ?? 'Host',
        maxPlayers: maxPlayers,
        gameRules: gameRules,
        isPrivate: isPrivate,
        players: [hostPlayer],
        status: RoomStatus.waiting,
        playerWins: {user.uid: 0},
        createdAt: DateTime.now(),
        calledNumbers: [],
        turnTimeLimit: TURN_DURATION,
        requiredWins: requiredWins,
        totalRounds: requiredWins * 2 - 1,
        roundHistory: [],
      );
      await _firestore.collection('rooms').doc(roomId).set(room.toFirestore());
      state = state.copyWith(isLoading: false);
      return roomId;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return null;
    }
  }

  Future<bool> joinRoom(String roomId) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');
      final roomDoc = await _firestore.collection('rooms').doc(roomId).get();
      if (!roomDoc.exists) throw Exception('Room not found');
      final room = Room.fromFirestore(roomDoc);
      if (room.players.length >= room.maxPlayers) throw Exception('Room is full');
      if (room.status != RoomStatus.waiting) throw Exception('Game has already started');
      if (room.players.any((p) => p.userId == user.uid)) throw Exception('You are already in this room');

      final newPlayer = Player(
        userId: user.uid,
        userName: user.displayName ?? 'Player',
        board: List.generate(5, (_) => List.filled(5, 0)),
        markedCells: List.generate(5, (_) => List.filled(5, false)),
        status: PlayerStatus.waiting,
        joinedAt: DateTime.now(),
      );
      await _firestore.collection('rooms').doc(roomId).update({
        'players': FieldValue.arrayUnion([newPlayer.toMap()]),
        'playerWins.${user.uid}': 0,
      });
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  // FIXED: Memory leak prevention with proper cancellation
  void listenToRoom(String roomId) {
    if (_isListening) return;

    _roomSubscription?.cancel();
    _turnTimer?.cancel();
    _roomSubscription = null;
    _turnTimer = null;

    _isListening = true;

    Future.delayed(Duration.zero, () {
      _roomSubscription = _firestore.collection('rooms').doc(roomId).snapshots().listen((snapshot) {
        if (snapshot.exists) {
          final room = Room.fromFirestore(snapshot);

          // NEW: Check if current user was kicked
          final isStillInRoom = room.players.any((p) => p.userId == state.currentUserId);
          if (!isStillInRoom && state.currentUserId != null) {
            // User was kicked, clean up and show message
            _roomSubscription?.cancel();
            _turnTimer?.cancel();
            state = MultiplayerState(
              currentUserId: state.currentUserId,
              savedGames: state.savedGames,
              error: "You have been removed from the room by the host",
            );
            return;
          }
          // END NEW CODE

          state = state.copyWith(room: room, isLoading: false, error: null);

          if (room.status == RoomStatus.playing && room.players.length == 1) {
            _declareLastPlayerWinner(roomId, room);
            return;
          }
          if (room.status == RoomStatus.playing) {
            _saveGameState(roomId);
          }
          if (room.status == RoomStatus.playing && room.currentPlayerId == state.currentUserId) {
            _startTurnTimer(room);
          } else {
            _turnTimer?.cancel();
            if (state.timeRemaining != TURN_DURATION) {
              state = state.copyWith(timeRemaining: TURN_DURATION);
            }
          }
        } else {
          _handleRoomDeletion();
        }
      }, onError: (error) {
        state = state.copyWith(isLoading: false, error: "Error listening to room: $error");
      });
      _isListening = false;
    });
  }

  Future<void> _declareLastPlayerWinner(String roomId, Room room) async {
    try {
      final lastPlayer = room.players.first;
      final updatedWins = Map<String, int>.from(room.playerWins);
      updatedWins[lastPlayer.userId] = room.requiredWins;
      final updatedHistory = List<RoundResult>.from(room.roundHistory)
        ..add(RoundResult(
          roundNumber: room.currentRound,
          winnerId: lastPlayer.userId,
          winnerName: lastPlayer.userName,
          timestamp: DateTime.now(),
        ));
      await _firestore.collection('rooms').doc(roomId).update({
        'status': RoomStatus.gameComplete.toString().split('.').last,
        'playerWins': updatedWins,
        'roundHistory': updatedHistory.map((r) => r.toMap()).toList(),
        'completedAt': FieldValue.serverTimestamp(),
      });

      // FIXED: Update stats for game complete, not just rounds
      await _updateUserStats(lastPlayer.userId, true);
      await _clearSavedGameState(lastPlayer.userId, roomId);

      final completedRoom = room.copyWith(
        status: RoomStatus.gameComplete,
        playerWins: updatedWins,
        roundHistory: updatedHistory,
      );
      await _saveGameHistory(completedRoom, lastPlayer.userId);
    } catch (e) {
      print('Error declaring last player winner: $e');
    }
  }

  void _handleRoomDeletion() {
    _roomSubscription?.cancel();
    _turnTimer?.cancel();
    state = MultiplayerState(
      currentUserId: state.currentUserId,
      savedGames: state.savedGames,
      error: null,
    );
  }

  Future<void> fillBoardRandomly(String roomId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;
      final numbers = List.generate(25, (i) => i + 1)..shuffle();
      final board = List.generate(5, (row) => List.generate(5, (col) => numbers[row * 5 + col]));
      await updatePlayerBoard(roomId, board);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> updatePlayerBoard(String roomId, List<List<int>> board) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;
      final roomDoc = await _firestore.collection('rooms').doc(roomId).get();
      final room = Room.fromFirestore(roomDoc);
      final updatedPlayers = room.players.map((p) {
        if (p.userId == user.uid) {
          return p.copyWith(board: board, hasFilledBoard: true);
        }
        return p;
      }).toList();
      await _firestore.collection('rooms').doc(roomId).update({
        'players': updatedPlayers.map((p) => p.toMap()).toList(),
      });
      if (updatedPlayers.every((p) => p.hasFilledBoard)) {
        await _startGame(roomId);
      }
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> moveToFillBoardPhase(String roomId) async {
    try {
      await _firestore.collection('rooms').doc(roomId).update({
        'status': RoomStatus.fillBoard.toString().split('.').last,
      });
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> _startGame(String roomId) async {
    try {
      final roomDoc = await _firestore.collection('rooms').doc(roomId).get();
      final room = Room.fromFirestore(roomDoc);
      await _firestore.collection('rooms').doc(roomId).update({
        'status': RoomStatus.playing.toString().split('.').last,
        'gameStartedAt': FieldValue.serverTimestamp(),
        'currentPlayerId': room.players.first.userId,
        'currentTurnStartTime': FieldValue.serverTimestamp(),
        'turnTimeLimit': TURN_DURATION,
      });
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> toggleCell(String roomId, int row, int col) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await _firestore.runTransaction((transaction) async {
        final roomRef = _firestore.collection('rooms').doc(roomId);
        final roomDoc = await transaction.get(roomRef);
        if (!roomDoc.exists) throw Exception("Room not found");

        final room = Room.fromFirestore(roomDoc);

        if (room.status != RoomStatus.playing || room.currentPlayerId != user.uid) return;

        final playerIndex = room.players.indexWhere((p) => p.userId == user.uid);
        if (playerIndex == -1 || room.players[playerIndex].markedCells[row][col]) return;

        final int cellValue = room.players[playerIndex].board[row][col];
        final updatedCalledNumbers = List<int>.from(room.calledNumbers);
        if (!updatedCalledNumbers.contains(cellValue)) {
          updatedCalledNumbers.add(cellValue);
        }

        // Update all players' boards with the called number
        final updatedPlayers = room.players.map((p) {
          List<List<bool>> newMarkedCells = List.from(p.markedCells.map((r) => List<bool>.from(r)));
          for (int r = 0; r < 5; r++) {
            for (int c = 0; c < 5; c++) {
              if (p.board[r][c] == cellValue) {
                newMarkedCells[r][c] = true;
              }
            }
          }
          return p.copyWith(markedCells: newMarkedCells);
        }).toList();

        // FIXED: Only check the current player for BINGO
        final currentPlayer = updatedPlayers[playerIndex];
        final hasWon = checkBingo(currentPlayer.markedCells);

        if (hasWon) {
          // Current player won the round
          final winnerId = user.uid;
          final updatedWins = Map<String, int>.from(room.playerWins);
          updatedWins[winnerId] = (updatedWins[winnerId] ?? 0) + 1;

          final updatedHistory = List<RoundResult>.from(room.roundHistory);
          updatedHistory.add(RoundResult(
            roundNumber: room.currentRound,
            winnerId: winnerId,
            winnerName: currentPlayer.userName,
            timestamp: DateTime.now(),
          ));

          if ((updatedWins[winnerId] ?? 0) >= room.requiredWins) {
            // GAME COMPLETE
            transaction.update(roomRef, {
              'status': RoomStatus.gameComplete.toString().split('.').last,
              'playerWins': updatedWins,
              'players': updatedPlayers.map((p) => p.toFirestoreMap()).toList(),
              'calledNumbers': updatedCalledNumbers,
              'roundHistory': updatedHistory.map((r) => r.toMap()).toList(),
              'completedAt': FieldValue.serverTimestamp(),
            });

            // Update stats for ALL players when game completes
            Future.delayed(const Duration(milliseconds: 500), () async {
              for (final player in updatedPlayers) {
                final isWinner = player.userId == winnerId;
                await _updateUserStats(player.userId, isWinner);
                await _clearSavedGameState(player.userId, roomId);
              }
              final completedRoom = room.copyWith(
                status: RoomStatus.gameComplete,
                playerWins: updatedWins,
                roundHistory: updatedHistory,
                players: updatedPlayers,
              );
              await _saveGameHistory(completedRoom, winnerId);
            });
          } else {
            // ROUND COMPLETE
            transaction.update(roomRef, {
              'status': RoomStatus.roundComplete.toString().split('.').last,
              'currentRound': room.currentRound + 1,
              'playerWins': updatedWins,
              'players': updatedPlayers.map((p) => p.toFirestoreMap()).toList(),
              'calledNumbers': updatedCalledNumbers,
              'roundHistory': updatedHistory.map((r) => r.toMap()).toList(),
            });
          }
        } else {
          // No BINGO - move to next turn
          final currentIndex = room.players.indexWhere((p) => p.userId == room.currentPlayerId);
          final nextIndex = (currentIndex + 1) % room.players.length;
          final nextPlayerId = room.players[nextIndex].userId;

          transaction.update(roomRef, {
            'players': updatedPlayers.map((p) => p.toFirestoreMap()).toList(),
            'calledNumbers': updatedCalledNumbers,
            'currentPlayerId': nextPlayerId,
            'currentTurnStartTime': FieldValue.serverTimestamp(),
          });
        }
      });
    } catch (e) {
      state = state.copyWith(error: "An error occurred: ${e.toString()}");
    }
  }

  Future<void> startNextRoundImmediate(String roomId) async {
    try {
      final roomRef = _firestore.collection('rooms').doc(roomId);
      final roomDoc = await roomRef.get();
      if (!roomDoc.exists) return;
      final room = Room.fromFirestore(roomDoc);
      if (room.status != RoomStatus.roundComplete) return;
      final updatedPlayers = room.players.map((p) => p.copyWith(
        board: List.generate(5, (_) => List.filled(5, 0)),
        markedCells: List.generate(5, (_) => List.filled(5, false)),
        hasFilledBoard: false,
      )).toList();
      await roomRef.update({
        'status': RoomStatus.fillBoard.toString().split('.').last,
        'players': updatedPlayers.map((p) => p.toFirestoreMap()).toList(),
        'calledNumbers': [],
      });
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> _autoStrike(String roomId) async {
    final room = state.room;
    if (room == null || room.currentPlayerId == null) return;
    final currentPlayer = room.players.firstWhere((p) => p.userId == room.currentPlayerId);
    List<Map<String, int>> unmarkedCells = [];
    for (int r = 0; r < 5; r++) {
      for (int c = 0; c < 5; c++) {
        if (!currentPlayer.markedCells[r][c]) {
          unmarkedCells.add({'row': r, 'col': c});
        }
      }
    }
    if (unmarkedCells.isEmpty) {
      await _nextTurn(room);
      return;
    }
    final randomCell = unmarkedCells[Random().nextInt(unmarkedCells.length)];
    await toggleCell(roomId, randomCell['row']!, randomCell['col']!);
  }

  // FIXED: Proper bounds checking
  Future<void> _nextTurn(Room room) async {
    try {
      if (room.players.isEmpty) return;
      final currentIndex = room.players.indexWhere((p) => p.userId == room.currentPlayerId);
      if (currentIndex == -1) return;

      final nextIndex = (currentIndex + 1) % room.players.length;
      if (nextIndex >= room.players.length || nextIndex < 0) return;

      final nextPlayerId = room.players[nextIndex].userId;
      await _firestore.collection('rooms').doc(room.roomId).update({
        'currentPlayerId': nextPlayerId,
        'currentTurnStartTime': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      state = state.copyWith(error: "Failed to advance turn: $e");
    }
  }

  void _startTurnTimer(Room room) {
    _turnTimer?.cancel();
    final serverStartTime = room.currentTurnStartTime ?? DateTime.now();
    final elapsed = DateTime.now().difference(serverStartTime).inSeconds;
    final remaining = TURN_DURATION - elapsed;
    state = state.copyWith(timeRemaining: remaining > 0 ? remaining : 0);
    _turnTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.timeRemaining > 0) {
        state = state.copyWith(timeRemaining: state.timeRemaining - 1);
      } else {
        timer.cancel();
        if (state.room?.roomId == room.roomId && state.room?.currentPlayerId == state.currentUserId) {
          _autoStrike(room.roomId);
        }
      }
    });
  }

  // FIXED: Properly save game history for ALL players
  Future<void> _saveGameHistory(Room room, String winnerId) async {
    try {
      final gameHistoryRef = _firestore.collection('game_history').doc();

      final gameData = {
        'gameId': gameHistoryRef.id,
        'roomId': room.roomId,
        'gameMode': room.gameRules,
        'winnerId': winnerId,
        'winnerName': room.players.firstWhere((p) => p.userId == winnerId).userName,
        'players': room.players.map((p) => {
          'userId': p.userId,
          'userName': p.userName,
          'finalWins': room.playerWins[p.userId] ?? 0,
        }).toList(),
        'totalRounds': room.currentRound,
        'roundHistory': room.roundHistory.map((r) => r.toMap()).toList(),
        'completedAt': FieldValue.serverTimestamp(),
        'abandoned': room.abandoned,
      };

      await gameHistoryRef.set(gameData);

      // Save to each player's personal history
      for (final player in room.players) {
        await _firestore
            .collection('users')
            .doc(player.userId)
            .collection('game_history')
            .doc(gameHistoryRef.id)
            .set({
          ...gameData,
          'isWinner': player.userId == winnerId,
        });
      }
    } catch (e) {
      print('Error saving game history: $e');
    }
  }

  // FIXED: Update stats in the users collection (not subcollection)
  Future<void> _updateUserStats(String userId, bool won) async {
    try {
      final userRef = _firestore.collection('users').doc(userId);
      await _firestore.runTransaction((transaction) async {
        final userDoc = await transaction.get(userRef);
        final data = userDoc.data();

        final int currentGamesPlayed = data?['gamesPlayed'] ?? 0;
        final int currentWins = data?['wins'] ?? 0;
        final int currentLosses = data?['losses'] ?? 0;

        final Map<String, dynamic> updatedStats = {
          'gamesPlayed': currentGamesPlayed + 1,
          'wins': won ? currentWins + 1 : currentWins,
          'losses': won ? currentLosses : currentLosses + 1,
          'lastGameAt': FieldValue.serverTimestamp(),
        };

        transaction.set(userRef, updatedStats, SetOptions(merge: true));
      });
      print('Updated stats for $userId: won=$won');
    } catch (e) {
      print('Error updating user stats for $userId: $e');
    }
  }

  Future<void> _clearSavedGameState(String userId, String roomId) async {
    try {
      await _firestore.collection('user_game_states').doc(userId).update({
        roomId: FieldValue.delete()
      });
    } catch (e) {
      print('Error clearing saved game state for $userId: $e');
    }
  }

  Future<void> leaveRoom(String roomId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;
      _roomSubscription?.cancel();
      _turnTimer?.cancel();
      final roomRef = _firestore.collection('rooms').doc(roomId);
      final roomDoc = await roomRef.get();
      if (!roomDoc.exists) {
        state = MultiplayerState(currentUserId: state.currentUserId);
        return;
      }
      final room = Room.fromFirestore(roomDoc);
      if (room.status == RoomStatus.gameComplete) {
        await _clearSavedGameState(user.uid, roomId);
        state = MultiplayerState(currentUserId: state.currentUserId);
        return;
      }
      if (room.hostId == user.uid) {
        await roomRef.update({
          'status': RoomStatus.gameComplete.toString().split('.').last,
          'completedAt': FieldValue.serverTimestamp(),
          'abandoned': true,
        });
        for (var player in room.players) {
          await _clearSavedGameState(player.userId, roomId);
        }
      } else {
        final updatedPlayers = room.players.where((p) => p.userId != user.uid).toList();
        if (room.status == RoomStatus.playing && updatedPlayers.length == 1) {
          final lastPlayer = updatedPlayers.first;
          final updatedWins = Map<String, int>.from(room.playerWins);
          updatedWins[lastPlayer.userId] = room.requiredWins;
          final updatedHistory = List<RoundResult>.from(room.roundHistory)
            ..add(RoundResult(
              roundNumber: room.currentRound,
              winnerId: lastPlayer.userId,
              winnerName: lastPlayer.userName,
              timestamp: DateTime.now(),
            ));
          await roomRef.update({
            'status': RoomStatus.gameComplete.toString().split('.').last,
            'players': updatedPlayers.map((p) => p.toFirestoreMap()).toList(),
            'playerWins': updatedWins,
            'roundHistory': updatedHistory.map((r) => r.toMap()).toList(),
            'completedAt': FieldValue.serverTimestamp(),
          });
          await _updateUserStats(lastPlayer.userId, true);
          await _clearSavedGameState(lastPlayer.userId, roomId);
        } else {
          // FIXED: Proper next player calculation when someone leaves
          if (room.status == RoomStatus.playing && room.currentPlayerId == user.uid) {
            final currentIndex = room.players.indexWhere((p) => p.userId == user.uid);
            int nextIndex = currentIndex;
            if (nextIndex >= updatedPlayers.length) {
              nextIndex = 0;
            }
            if (updatedPlayers.isNotEmpty) {
              final nextPlayerId = updatedPlayers[nextIndex].userId;
              await roomRef.update({
                'players': updatedPlayers.map((p) => p.toFirestoreMap()).toList(),
                'currentPlayerId': nextPlayerId,
                'currentTurnStartTime': FieldValue.serverTimestamp(),
              });
            }
          } else {
            await roomRef.update({
              'players': updatedPlayers.map((p) => p.toFirestoreMap()).toList(),
            });
          }
        }
        await _clearSavedGameState(user.uid, roomId);
      }
      state = MultiplayerState(currentUserId: state.currentUserId);
    } catch (e) {
      print('Error leaving room: $e');
      state = MultiplayerState(currentUserId: state.currentUserId);
    }
  }
  Future<void> kickPlayer(String roomId, String playerUserId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      await _firestore.runTransaction((transaction) async {
        final roomRef = _firestore.collection('rooms').doc(roomId);
        final roomDoc = await transaction.get(roomRef);

        if (!roomDoc.exists) {
          throw Exception("Room not found");
        }

        final room = Room.fromFirestore(roomDoc);

        // Only host can kick players
        if (room.hostId != user.uid) {
          throw Exception("Only the host can kick players");
        }

        // Can't kick yourself
        if (playerUserId == user.uid) {
          throw Exception("Cannot kick yourself");
        }

        // Remove the player from the room
        final updatedPlayers = room.players
            .where((p) => p.userId != playerUserId)
            .toList();

        if (updatedPlayers.isEmpty) {
          throw Exception("Cannot kick the last player");
        }

        // Remove player from playerWins map
        final updatedPlayerWins = Map<String, int>.from(room.playerWins);
        updatedPlayerWins.remove(playerUserId);

        // Handle current turn if kicked player was playing
        if (room.status == RoomStatus.playing &&
            room.currentPlayerId == playerUserId) {
          // Find the next player
          final kickedPlayerIndex = room.players
              .indexWhere((p) => p.userId == playerUserId);

          int nextIndex = kickedPlayerIndex;
          if (nextIndex >= updatedPlayers.length) {
            nextIndex = 0;
          }

          final nextPlayerId = updatedPlayers[nextIndex].userId;

          transaction.update(roomRef, {
            'players': updatedPlayers.map((p) => p.toFirestoreMap()).toList(),
            'playerWins': updatedPlayerWins,
            'currentPlayerId': nextPlayerId,
            'currentTurnStartTime': FieldValue.serverTimestamp(),
          });
        } else {
          // Just remove the player
          transaction.update(roomRef, {
            'players': updatedPlayers.map((p) => p.toFirestoreMap()).toList(),
            'playerWins': updatedPlayerWins,
          });
        }

        // Clear the kicked player's saved game state
        Future.delayed(const Duration(milliseconds: 300), () async {
          await _clearSavedGameState(playerUserId, roomId);
        });
      });

      state = state.copyWith(error: null);
    } catch (e) {
      state = state.copyWith(error: e.toString());
      print('Error kicking player: $e');
    }
  }

  @override
  void dispose() {
    _roomSubscription?.cancel();
    _turnTimer?.cancel();
    super.dispose();
  }
}