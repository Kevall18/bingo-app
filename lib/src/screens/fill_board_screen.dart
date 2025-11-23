import 'package:bingo_app/src/controllers/multiplayer_controller.dart';
import 'package:bingo_app/src/controllers/multiplayer_state.dart';
import 'package:bingo_app/src/models/room_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bingo_app/src/utils/bingo_theme.dart';

import 'multiplayer_game_screen.dart';

class FillBoardScreen extends ConsumerStatefulWidget {
  final String roomId;

  const FillBoardScreen({super.key, required this.roomId});

  @override
  ConsumerState<FillBoardScreen> createState() => _FillBoardScreenState();
}

class _FillBoardScreenState extends ConsumerState<FillBoardScreen> {
  List<List<int>> board = List.generate(5, (_) => List.filled(5, 0));
  int currentNumber = 1;
  bool isBoardFilled = false;

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final multiplayerState = ref.watch(multiplayerControllerProvider);
    final controller = ref.read(multiplayerControllerProvider.notifier);

    final room = multiplayerState.room;
    final currentUserId = multiplayerState.currentUserId;

    // Navigate to game screen when all players are ready
    ref.listen<MultiplayerState>(multiplayerControllerProvider, (previous, next) {
      if (next.room?.status == RoomStatus.playing &&
          previous?.room?.status != RoomStatus.playing) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => MultiplayerGameScreen(roomId: widget.roomId),
          ),
        );
      }
    });

    if (room == null) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: theme.gradientColors,
            ),
          ),
          child: const Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final currentPlayer = room.players.firstWhere(
          (p) => p.userId == currentUserId,
      orElse: () => room.players.first,
    );

    final playersReady = room.players.where((p) => p.hasFilledBoard).length;
    final totalPlayers = room.players.length;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: theme.gradientColors,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text(
                      'Fill Your Board',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: theme.primaryTextColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap cells to fill numbers 1-25 or use random fill',
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.secondaryTextColor,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              // Players Ready Status
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.black.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.people, color: theme.iconColor, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Players Ready: $playersReady/$totalPlayers',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: theme.primaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),

              // Board
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: GridView.builder(
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 5,
                          crossAxisSpacing: 4,
                          mainAxisSpacing: 4,
                        ),
                        itemCount: 25,
                        itemBuilder: (context, index) {
                          int row = index ~/ 5;
                          int col = index % 5;
                          int cellValue = board[row][col];

                          return GestureDetector(
                            onTap: isBoardFilled
                                ? null
                                : () => _handleCellTap(row, col),
                            child: Container(
                              decoration: BoxDecoration(
                                color: cellValue > 0
                                    ? theme.unmarkedCellColor
                                    : Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: cellValue > 0
                                      ? theme.onlineButtonColor
                                      : Colors.grey,
                                  width: 2,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  cellValue > 0 ? cellValue.toString() : '',
                                  style: TextStyle(
                                    color: theme.primaryTextColor,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),

              // Current Number Display
              if (!isBoardFilled && currentNumber <= 25)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    decoration: BoxDecoration(
                      color: theme.onlineButtonColor,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Text(
                      'Next Number: $currentNumber',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: theme.primaryTextColor,
                      ),
                    ),
                  ),
                ),

              // Buttons
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    if (!isBoardFilled)
                      Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: 60,
                            child: ElevatedButton.icon(
                              onPressed: _fillBoardRandomly,
                              icon: const Icon(Icons.shuffle),
                              label: const Text(
                                'Fill Randomly',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.accentButtonBgColor,
                                foregroundColor: theme.accentButtonFgColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                elevation: 5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 60,
                            child: ElevatedButton(
                              onPressed: _resetBoard,
                              child: const Text(
                                'Reset Board',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.utilityButtonBgColor,
                                foregroundColor: theme.utilityButtonFgColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                elevation: 3,
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.green,
                                width: 2,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.check_circle, color: Colors.green, size: 28),
                                const SizedBox(width: 12),
                                Text(
                                  'Board Ready!',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: theme.primaryTextColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (playersReady < totalPlayers)
                            Text(
                              'Waiting for other players...',
                              style: TextStyle(
                                fontSize: 16,
                                color: theme.secondaryTextColor,
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleCellTap(int row, int col) {
    if (board[row][col] == 0 && currentNumber <= 25) {
      setState(() {
        board[row][col] = currentNumber;
        currentNumber++;

        if (currentNumber > 25) {
          isBoardFilled = true;
          _submitBoard();
        }
      });
    }
  }

  void _fillBoardRandomly() {
    final controller = ref.read(multiplayerControllerProvider.notifier);
    controller.fillBoardRandomly(widget.roomId);

    setState(() {
      final numbers = List.generate(25, (i) => i + 1);
      numbers.shuffle();

      int index = 0;
      for (int row = 0; row < 5; row++) {
        for (int col = 0; col < 5; col++) {
          board[row][col] = numbers[index];
          index++;
        }
      }
      currentNumber = 26;
      isBoardFilled = true;
    });
  }

  void _resetBoard() {
    setState(() {
      board = List.generate(5, (_) => List.filled(5, 0));
      currentNumber = 1;
      isBoardFilled = false;
    });
  }

  void _submitBoard() {
    final controller = ref.read(multiplayerControllerProvider.notifier);
    controller.updatePlayerBoard(widget.roomId, board);
  }
}