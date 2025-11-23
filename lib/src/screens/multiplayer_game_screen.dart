import 'package:bingo_app/src/controllers/multiplayer_controller.dart';
import 'package:bingo_app/src/controllers/multiplayer_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bingo_app/src/utils/bingo_theme.dart';
import 'package:confetti/confetti.dart';
import 'package:bingo_app/src/models/room_model.dart';
import 'game_results_screen.dart';

class MultiplayerGameScreen extends ConsumerStatefulWidget {
  final String roomId;
  const MultiplayerGameScreen({super.key, required this.roomId});

  @override
  ConsumerState<MultiplayerGameScreen> createState() =>
      _MultiplayerGameScreenState();
}

class _MultiplayerGameScreenState
    extends ConsumerState<MultiplayerGameScreen> with WidgetsBindingObserver {
  late ConfettiController _confettiController;
  bool _isReconnecting = false;
  String? _lastRoundWinner;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _confettiController =
        ConfettiController(duration: const Duration(seconds: 2));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(multiplayerControllerProvider.notifier).listenToRoom(widget.roomId);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _confettiController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed && !_isReconnecting) {
      _isReconnecting = true;
      ref
          .read(multiplayerControllerProvider.notifier)
          .reconnectToGame(widget.roomId)
          .then((success) {
        if (!success && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to reconnect to game')),
          );
        }
        _isReconnecting = false;
      });
    }
  }

  Player? _getCurrentPlayerData(Room room, String? currentUserId) {
    if (currentUserId == null) return null;
    try {
      return room.players.firstWhere((p) => p.userId == currentUserId);
    } catch (e) {
      return null;
    }
  }

  List<List<int>> _getWinningLines(List<List<bool>> markedCells) {
    List<List<int>> winningLines = [];

    // Check rows
    for (int row = 0; row < 5; row++) {
      if (markedCells[row].every((cell) => cell)) {
        winningLines.add(List.generate(5, (col) => row * 5 + col));
      }
    }

    // Check columns
    for (int col = 0; col < 5; col++) {
      if (List.generate(5, (row) => markedCells[row][col]).every((cell) => cell)) {
        winningLines.add(List.generate(5, (row) => row * 5 + col));
      }
    }

    // Check diagonal (top-left to bottom-right)
    if (List.generate(5, (i) => markedCells[i][i]).every((cell) => cell)) {
      winningLines.add(List.generate(5, (i) => i * 5 + i));
    }

    // Check diagonal (top-right to bottom-left)
    if (List.generate(5, (i) => markedCells[i][4 - i]).every((cell) => cell)) {
      winningLines.add(List.generate(5, (i) => i * 5 + (4 - i)));
    }

    return winningLines;
  }

  int _countCompletedLines(List<List<bool>> markedCells) {
    return _getWinningLines(markedCells).length;
  }

  void _showThemePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: ref.read(themeProvider).gradientColors[1],
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '🎨 Choose Theme',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: ref.read(themeProvider).primaryTextColor,
              ),
            ),
            const SizedBox(height: 20),
            ...bingoThemes.map((theme) {
              final isSelected = ref.read(themeProvider).name == theme.name;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      ref.read(themeProvider.notifier).state = theme;
                      Navigator.pop(context);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: theme.gradientColors,
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? Colors.white : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSelected ? Icons.check_circle : Icons.circle_outlined,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            theme.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final multiplayerState = ref.watch(multiplayerControllerProvider);
    final controller = ref.read(multiplayerControllerProvider.notifier);

    final room = multiplayerState.room;
    final currentUserId = multiplayerState.currentUserId;

    ref.listen<MultiplayerState>(multiplayerControllerProvider, (previous, next) {
      if (!mounted) return;

      final prevStatus = previous?.room?.status;
      final nextStatus = next.room?.status;

      if (nextStatus == RoomStatus.roundComplete && prevStatus != RoomStatus.roundComplete) {
        _confettiController.play();

        if (next.room != null && previous?.room != null) {
          next.room!.playerWins.forEach((userId, wins) {
            final prevWins = previous!.room!.playerWins[userId] ?? 0;
            if (wins > prevWins) {
              final winner = next.room!.players.firstWhere((p) => p.userId == userId);
              _lastRoundWinner = winner.userName;
            }
          });
        }

        Future.delayed(const Duration(seconds: 3), () {
          if (mounted && ref.read(multiplayerControllerProvider).room?.status == RoomStatus.roundComplete) {
            controller.startNextRoundImmediate(widget.roomId);
          }
        });
      }

      if (nextStatus == RoomStatus.gameComplete && prevStatus != RoomStatus.gameComplete) {
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                  builder: (context) => GameResultsScreen(roomId: widget.roomId)),
            );
          }
        });
      }

      if (next.error != null && previous?.error != next.error && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.error!), backgroundColor: Colors.red),
        );
      }
    });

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
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              if (multiplayerState.isLoading)
                const Center(child: CircularProgressIndicator()),

              if (room != null)
                _buildGameContent(context, theme, room, currentUserId, controller, multiplayerState)
              else if (!multiplayerState.isLoading)
                Center(child: Text("Waiting for room data...", style: TextStyle(color: theme.primaryTextColor))),

              Align(
                alignment: Alignment.topCenter,
                child: ConfettiWidget(
                  confettiController: _confettiController,
                  blastDirectionality: BlastDirectionality.explosive,
                  shouldLoop: false,
                  colors: const [
                    Colors.green, Colors.blue, Colors.pink,
                    Colors.orange, Colors.purple
                  ],
                ),
              ),

              if (room != null && room.status == RoomStatus.roundComplete)
                _buildRoundCompleteOverlay(theme, room, currentUserId),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGameContent(BuildContext context, BingoTheme theme, Room room,
      String? currentUserId, MultiplayerController controller, MultiplayerState multiplayerState) {

    final currentPlayer = _getCurrentPlayerData(room, currentUserId);
    if (currentPlayer == null) {
      return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Error: Your player data could not be found.', style: TextStyle(color: theme.primaryTextColor)),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text('Return to Home'),
              ),
            ],
          )
      );
    }

    if (room.status == RoomStatus.fillBoard) {
      return _buildFillBoardPhase(context, theme, room, currentPlayer, controller);
    }

    final bool isMyTurn = room.currentPlayerId == currentUserId;
    final completedLines = _countCompletedLines(currentPlayer.markedCells);
    final winningLines = _getWinningLines(currentPlayer.markedCells);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmallScreen = constraints.maxWidth < 400;

        return Column(
          children: [
            _buildTopBar(theme, room, controller, isMyTurn, multiplayerState.timeRemaining),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 8.0 : 16.0, vertical: 16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildTurnIndicator(theme, room, isMyTurn, ref),
                        const SizedBox(height: 16),
                        _buildBingoProgress(theme, completedLines, isSmallScreen),
                        const SizedBox(height: 24),
                        _buildResponsiveBingoBoard(context, theme, currentPlayer, isMyTurn, controller, constraints, winningLines),
                        const SizedBox(height: 24),
                        _buildPlayersList(theme, room, currentUserId),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPlayersList(BingoTheme theme, Room room, String? currentUserId) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.people, color: theme.iconColor, size: 20),
              const SizedBox(width: 8),
              Text(
                'Players',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: theme.primaryTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...room.players.map((player) {
            final isCurrentPlayer = player.userId == currentUserId;
            final isCurrentTurn = player.userId == room.currentPlayerId;
            final wins = room.playerWins[player.userId] ?? 0;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isCurrentPlayer
                    ? theme.onlineButtonColor.withOpacity(0.3)
                    : Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isCurrentTurn ? theme.onlineButtonColor : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: theme.onlineButtonColor,
                    child: Text(
                      player.userName[0].toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      player.userName,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isCurrentPlayer ? FontWeight.bold : FontWeight.normal,
                        color: theme.primaryTextColor,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isCurrentTurn)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: theme.onlineButtonColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Turn',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Text(
                    '$wins',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: theme.accentButtonBgColor,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.emoji_events, color: theme.accentButtonBgColor, size: 16),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildFillBoardPhase(BuildContext context, BingoTheme theme, Room room,
      Player currentPlayer, MultiplayerController controller) {
    final hasFilledBoard = currentPlayer.hasFilledBoard;
    final allPlayersFilled = room.players.every((p) => p.hasFilledBoard);
    final filledCount = room.players.where((p) => p.hasFilledBoard).length;

    return Column(
      children: [
        _buildTopBar(theme, room, controller, false, 0),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(Icons.grid_on, color: theme.iconColor, size: 80),
                const SizedBox(height: 20),
                Text(
                  room.currentRound == 1 ? 'Fill Your Board' : 'New Round - Fill Your Board',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: theme.primaryTextColor,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'Round ${room.currentRound}/${room.totalRounds}',
                  style: TextStyle(
                    fontSize: 18,
                    color: theme.secondaryTextColor,
                  ),
                ),
                const SizedBox(height: 30),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Players Ready: $filledCount/${room.players.length}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryTextColor,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ...room.players.map((player) {
                        final isReady = player.hasFilledBoard;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isReady
                                ? Colors.green.withOpacity(0.3)
                                : Colors.white.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isReady ? Colors.green : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: theme.onlineButtonColor,
                                child: Text(
                                  player.userName[0].toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  player.userName,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: theme.primaryTextColor,
                                  ),
                                ),
                              ),
                              Icon(
                                isReady ? Icons.check_circle : Icons.hourglass_empty,
                                color: isReady ? Colors.green : theme.secondaryTextColor,
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                if (!hasFilledBoard) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        controller.fillBoardRandomly(widget.roomId);
                      },
                      icon: const Icon(Icons.shuffle, size: 28),
                      label: const Text(
                        'Fill Board Randomly',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.onlineButtonColor,
                        foregroundColor: theme.primaryTextColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.green, width: 2),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.check_circle, color: Colors.green, size: 32),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            allPlayersFilled
                                ? 'Starting game...'
                                : 'Waiting for other players...',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: theme.primaryTextColor,
                            ),
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (allPlayersFilled)
                    const Padding(
                      padding: EdgeInsets.only(top: 20),
                      child: CircularProgressIndicator(),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar(BingoTheme theme, Room room, MultiplayerController controller, bool isMyTurn, int timeRemaining) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.palette, color: theme.iconColor, size: 24),
            onPressed: _showThemePicker,
            tooltip: 'Change Theme',
          ),
          IconButton(
            icon: Icon(Icons.leaderboard, color: theme.iconColor, size: 24),
            onPressed: () => _showLeaderboardDialog(theme, room),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Round ${room.currentRound}/${room.totalRounds}',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: theme.primaryTextColor),
                ),
                Text(
                  'First to ${room.requiredWins}',
                  style: TextStyle(fontSize: 10, color: theme.secondaryTextColor),
                ),
              ],
            ),
          ),
          if (isMyTurn && room.status != RoomStatus.fillBoard)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: timeRemaining <= 3 ? Colors.red.shade700 : theme.onlineButtonColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.timer, color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    '${timeRemaining}s',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          IconButton(
            icon: Icon(Icons.exit_to_app, color: Colors.red[300], size: 24),
            onPressed: () => showDialog(
                context: context,
                builder: (ctx) => _buildLeaveDialog(ctx, theme, controller)),
          ),
        ],
      ),
    );
  }

  Widget _buildTurnIndicator(BingoTheme theme, Room room, bool isMyTurn, WidgetRef ref) {
    final currentPlayerTurn = room.players.firstWhere(
          (p) => p.userId == room.currentPlayerId,
      orElse: () => room.players.first,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isMyTurn ? theme.onlineButtonColor.withOpacity(0.3) : Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isMyTurn ? theme.onlineButtonColor : Colors.transparent,
          width: 2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isMyTurn ? Icons.touch_app : Icons.hourglass_empty, color: theme.iconColor, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              isMyTurn ? 'Your Turn!' : "${currentPlayerTurn.userName}'s Turn",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: theme.primaryTextColor),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBingoProgress(BingoTheme theme, int completedLines, bool isSmallScreen) {
    const bingoLetters = ['B', 'I', 'N', 'G', 'O'];
    final size = isSmallScreen ? 36.0 : 45.0;
    final fontSize = isSmallScreen ? 18.0 : 22.0;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(5, (index) {
          final isCompleted = index < completedLines;
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 4.0 : 8.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: isCompleted ? theme.onlineButtonColor : Colors.grey.withOpacity(0.3),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isCompleted ? Colors.white : Colors.grey,
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      bingoLetters[index],
                      style: TextStyle(
                        fontSize: fontSize,
                        fontWeight: FontWeight.bold,
                        color: isCompleted ? Colors.white : Colors.grey,
                      ),
                    ),
                  ),
                ),
                if (isCompleted)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Icon(Icons.check_circle, color: theme.onlineButtonColor, size: 14),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildResponsiveBingoBoard(
      BuildContext context,
      BingoTheme theme,
      Player player,
      bool isMyTurn,
      MultiplayerController controller,
      BoxConstraints constraints,
      List<List<int>> winningLines,
      ) {
    final screenWidth = constraints.maxWidth;
    final isMobile = screenWidth < 600;
    final boardPadding = isMobile ? 6.0 : 12.0;
    final cellSpacing = isMobile ? 3.0 : 6.0;
    final maxBoardWidth = isMobile ? screenWidth - 24 : 500.0;

    return Center(
      child: AbsorbPointer(
        absorbing: !isMyTurn || player.status == PlayerStatus.disconnected,
        child: Container(
          width: maxBoardWidth,
          padding: EdgeInsets.all(boardPadding),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.2),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isMyTurn ? theme.onlineButtonColor : Colors.transparent,
              width: 3,
            ),
          ),
          child: AspectRatio(
            aspectRatio: 1.0,
            child: Stack(
              children: [
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    crossAxisSpacing: cellSpacing,
                    mainAxisSpacing: cellSpacing,
                  ),
                  itemCount: 25,
                  itemBuilder: (context, index) {
                    final row = index ~/ 5;
                    final col = index % 5;
                    final number = player.board[row][col];
                    final isMarked = player.markedCells[row][col];

                    return GestureDetector(
                      onTap: () {
                        if (!isMarked && isMyTurn) {
                          controller.toggleCell(widget.roomId, row, col);
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        decoration: BoxDecoration(
                          color: isMarked ? theme.markedCellColor : theme.unmarkedCellColor,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: isMarked ? [
                            BoxShadow(color: theme.markedCellColor.withOpacity(0.7), blurRadius: 6),
                          ] : [],
                        ),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              number.toString(),
                              style: TextStyle(
                                fontSize: isMobile ? 16 : 22,
                                fontWeight: FontWeight.bold,
                                color: theme.primaryTextColor,
                                decoration: isMarked ? TextDecoration.lineThrough : TextDecoration.none,
                                decorationColor: theme.strikeThroughColor,
                                decorationThickness: 2.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                // Winning lines overlay
                if (winningLines.isNotEmpty)
                  IgnorePointer(
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: WinningLinePainter(winningLines, theme.strikeThroughColor, cellSpacing),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showLeaderboardDialog(BingoTheme theme, Room room) {
    final currentUserId = ref.read(multiplayerControllerProvider).currentUserId;
    final sortedPlayers = List<Player>.from(room.players)
      ..sort((a, b) {
        final aWins = room.playerWins[a.userId] ?? 0;
        final bWins = room.playerWins[b.userId] ?? 0;
        return bWins.compareTo(aWins);
      });

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.gradientColors[1],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.leaderboard, color: theme.iconColor),
            const SizedBox(width: 8),
            Text('Leaderboard', style: TextStyle(color: theme.primaryTextColor)),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: sortedPlayers.length,
            itemBuilder: (context, index) {
              final player = sortedPlayers[index];
              final wins = room.playerWins[player.userId] ?? 0;
              final isCurrentUser = player.userId == currentUserId;
              final position = index + 1;
              String posIndicator = '#$position';
              if (position == 1) posIndicator = '🥇';
              if (position == 2) posIndicator = '🥈';
              if (position == 3) posIndicator = '🥉';

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isCurrentUser ? theme.onlineButtonColor.withOpacity(0.3) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      child: Text(
                        posIndicator,
                        style: TextStyle(
                          fontSize: position <= 3 ? 24 : 16,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryTextColor,
                        ),
                      ),
                    ),
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: theme.onlineButtonColor,
                      child: Text(
                        player.userName[0].toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        player.userName,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: isCurrentUser ? FontWeight.bold : FontWeight.normal,
                          color: theme.primaryTextColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: theme.accentButtonBgColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$wins/${room.requiredWins}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: theme.accentButtonFgColor,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close', style: TextStyle(color: theme.onlineButtonColor)),
          ),
        ],
      ),
    );
  }

  Widget _buildRoundCompleteOverlay(BingoTheme theme, Room room, String? currentUserId) {
    final roundWinnerName = _lastRoundWinner ?? 'Someone';
    final isMe = room.players.any((p) => p.userName == roundWinnerName && p.userId == currentUserId);

    return Container(
      color: Colors.black.withOpacity(0.85),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(isMe ? Icons.emoji_events : Icons.celebration, color: isMe ? Colors.yellow : Colors.white, size: 80),
            const SizedBox(height: 20),
            Text(isMe ? 'You Won The Round!' : 'Round Complete!', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 10),
            Text('$roundWinnerName completed BINGO!', style: const TextStyle(fontSize: 18, color: Colors.white70)),
            const SizedBox(height: 30),
            const CircularProgressIndicator(color: Colors.white),
            const SizedBox(height: 10),
            const Text('Preparing next round...', style: TextStyle(fontSize: 16, color: Colors.white70)),
          ],
        ),
      ),
    );
  }

  AlertDialog _buildLeaveDialog(BuildContext context, BingoTheme theme, MultiplayerController controller) {
    return AlertDialog(
      backgroundColor: theme.gradientColors[1],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
          'Leave Game?', style: TextStyle(color: theme.primaryTextColor)),
      content: Text(
          'Are you sure you want to leave? If the host leaves, the game will end for everyone.',
          style: TextStyle(color: theme.secondaryTextColor)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
              'Cancel', style: TextStyle(color: theme.secondaryTextColor)),
        ),
        TextButton(
          onPressed: () {
            controller.leaveRoom(widget.roomId);
            Navigator.of(context).pop();
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
          child: const Text('Leave', style: TextStyle(color: Colors.red)),
        ),
      ],
    );
  }
}

// Custom painter for winning lines
class WinningLinePainter extends CustomPainter {
  final List<List<int>> winningLines;
  final Color lineColor;
  final double cellSpacing;

  WinningLinePainter(this.winningLines, this.lineColor, this.cellSpacing);

  @override
  void paint(Canvas canvas, Size size) {
    if (winningLines.isEmpty) return;

    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final actualCellSize = (size.width - (cellSpacing * 4)) / 5;

    for (var line in winningLines) {
      if (line.length != 5) continue;

      int firstIndex = line.first;
      int lastIndex = line.last;

      int firstRow = firstIndex ~/ 5;
      int firstCol = firstIndex % 5;
      int lastRow = lastIndex ~/ 5;
      int lastCol = lastIndex % 5;

      double startX = firstCol * (actualCellSize + cellSpacing) + actualCellSize / 2;
      double startY = firstRow * (actualCellSize + cellSpacing) + actualCellSize / 2;
      double endX = lastCol * (actualCellSize + cellSpacing) + actualCellSize / 2;
      double endY = lastRow * (actualCellSize + cellSpacing) + actualCellSize / 2;

      canvas.drawLine(
        Offset(startX, startY),
        Offset(endX, endY),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(WinningLinePainter oldDelegate) {
    return oldDelegate.winningLines != winningLines ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.cellSpacing != cellSpacing;
  }
}