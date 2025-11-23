import 'package:bingo_app/src/utils/bingo_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:confetti/confetti.dart';
import 'dart:math';

class SinglePlayerScreen extends ConsumerStatefulWidget {
  const SinglePlayerScreen({super.key});

  @override
  ConsumerState<SinglePlayerScreen> createState() => _SinglePlayerScreenState();
}

class _SinglePlayerScreenState extends ConsumerState<SinglePlayerScreen> {
  late ConfettiController _confettiController;
  List<List<int>> board = List.generate(5, (_) => List.filled(5, 0));
  Set<String> markedCells = {};
  bool isGameStarted = false;
  int currentNumber = 1;
  List<String> bingoLettersStruck = [];
  List<List<int>> winningLines = [];

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  void fillBoardRandomly() {
    setState(() {
      List<int> numbers = List.generate(25, (i) => i + 1);
      numbers.shuffle();

      int index = 0;
      for (int row = 0; row < 5; row++) {
        for (int col = 0; col < 5; col++) {
          board[row][col] = numbers[index];
          index++;
        }
      }

      isGameStarted = true;
      currentNumber = 26;
    });
  }

  void handleCellTap(int row, int col) {
    if (isGameStarted) {
      setState(() {
        String cellKey = '$row,$col';
        if (markedCells.contains(cellKey)) {
          markedCells.remove(cellKey);
        } else {
          markedCells.add(cellKey);
        }
        checkForBingo();
      });
    } else {
      if (board[row][col] == 0) {
        setState(() {
          board[row][col] = currentNumber;
          currentNumber++;

          if (currentNumber > 25) {
            isGameStarted = true;
          }
        });
      }
    }
  }

  void checkForBingo() {
    List<List<int>> currentWinningLines = [];

    // Check rows
    for (int row = 0; row < 5; row++) {
      bool rowBingo = true;
      for (int col = 0; col < 5; col++) {
        if (!markedCells.contains('$row,$col')) {
          rowBingo = false;
          break;
        }
      }
      if (rowBingo) {
        currentWinningLines.add(List.generate(5, (col) => row * 5 + col));
      }
    }

    // Check columns
    for (int col = 0; col < 5; col++) {
      bool colBingo = true;
      for (int row = 0; row < 5; row++) {
        if (!markedCells.contains('$row,$col')) {
          colBingo = false;
          break;
        }
      }
      if (colBingo) {
        currentWinningLines.add(List.generate(5, (row) => row * 5 + col));
      }
    }

    // Check diagonals
    bool diag1 = true, diag2 = true;
    for (int i = 0; i < 5; i++) {
      if (!markedCells.contains('$i,$i')) diag1 = false;
      if (!markedCells.contains('$i,${4 - i}')) diag2 = false;
    }
    if (diag1) {
      currentWinningLines.add(List.generate(5, (i) => i * 5 + i));
    }
    if (diag2) {
      currentWinningLines.add(List.generate(5, (i) => i * 5 + (4 - i)));
    }

    List<String> letters = ['B', 'I', 'N', 'G', 'O'];
    setState(() {
      winningLines = currentWinningLines;
      bingoLettersStruck = letters.take(currentWinningLines.length).toList();

      if (bingoLettersStruck.length == 5) {
        _confettiController.play();
      }
    });
  }

  void resetGame() {
    setState(() {
      board = List.generate(5, (_) => List.filled(5, 0));
      markedCells.clear();
      isGameStarted = false;
      currentNumber = 1;
      bingoLettersStruck.clear();
      winningLines.clear();
    });
  }

  void changeTheme() {
    final currentTheme = ref.read(themeProvider);
    final currentIndex = bingoThemes.indexOf(currentTheme);
    final nextIndex = (currentIndex + 1) % bingoThemes.length;
    ref.read(themeProvider.notifier).state = bingoThemes[nextIndex];
  }

  @override
  Widget build(BuildContext context) {
    // Watch the centralized provider
    final currentTheme = ref.watch(themeProvider);
    final screenSize = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: currentTheme.gradientColors,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    IconButton(
                      // FIX: Use iconColor
                      icon: Icon(Icons.arrow_back, color: currentTheme.iconColor, size: 28),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildHeaderLetter('B', bingoLettersStruck.contains('B'), currentTheme),
                          _buildHeaderLetter('I', bingoLettersStruck.contains('I'), currentTheme),
                          _buildHeaderLetter('N', bingoLettersStruck.contains('N'), currentTheme),
                          _buildHeaderLetter('G', bingoLettersStruck.contains('G'), currentTheme),
                          _buildHeaderLetter('O', bingoLettersStruck.contains('O'), currentTheme),
                        ],
                      ),
                    ),
                    IconButton(
                      // FIX: Use iconColor
                      icon: Icon(Icons.palette, color: currentTheme.iconColor, size: 28),
                      onPressed: changeTheme,
                      tooltip: 'Change Theme',
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: Stack(
                        children: [
                          GridView.builder(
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
                              bool isMarked = markedCells.contains('$row,$col');
                              int cellValue = board[row][col];

                              return GestureDetector(
                                onTap: () => handleCellTap(row, col),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isMarked
                                        ? currentTheme.markedCellColor
                                        : currentTheme.unmarkedCellColor,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Stack(
                                    children: [
                                      Center(
                                        child: Text(
                                          cellValue > 0 ? cellValue.toString() : '',
                                          style: TextStyle(
                                            // FIX: Use primaryTextColor
                                            color: currentTheme.primaryTextColor,
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      if (isMarked)
                                        Center(
                                          child: Icon(
                                            Icons.close,
                                            // FIX: Use primaryTextColor
                                            color: currentTheme.primaryTextColor,
                                            size: 32,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                          IgnorePointer(
                            child: CustomPaint(
                              size: Size.infinite,
                              painter: WinningLinePainter(winningLines, currentTheme.strikeThroughColor),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    // Status Messages
                    if (bingoLettersStruck.length == 5)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          // FIX: Use utilityButtonBgColor
                          color: currentTheme.utilityButtonBgColor,
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: Text(
                          'BINGO!',
                          style: TextStyle(
                            // FIX: Use utilityButtonFgColor
                            color: currentTheme.utilityButtonFgColor,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    else if (isGameStarted)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          // FIX: Use utilityButtonBgColor
                          color: currentTheme.utilityButtonBgColor,
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: Text(
                          bingoLettersStruck.isNotEmpty ? 'Keep Going!' : 'I lost!',
                          style: TextStyle(
                            // FIX: Use utilityButtonFgColor
                            color: currentTheme.utilityButtonFgColor,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                    // Buttons
                    if (isGameStarted)
                      SizedBox(
                        width: 200,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: resetGame,
                          style: ElevatedButton.styleFrom(
                            // FIX: Use utilityButton colors
                            backgroundColor: currentTheme.utilityButtonBgColor,
                            foregroundColor: currentTheme.utilityButtonFgColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                            elevation: 3,
                          ),
                          child: const Text(
                            'Restart',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    if (!isGameStarted)
                      SizedBox(
                        width: double.infinity,
                        height: 60,
                        child: ElevatedButton(
                          onPressed: fillBoardRandomly,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: currentTheme.accentButtonBgColor,
                            foregroundColor: currentTheme.accentButtonFgColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            elevation: 5,
                          ),
                          child: const Text(
                            'Fill Board Randomly',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: bingoLettersStruck.length == 5
          ? Align(
        alignment: Alignment.topCenter,
        child: ConfettiWidget(
          confettiController: _confettiController,
          blastDirectionality: BlastDirectionality.explosive,
          shouldLoop: false,
          colors: const [
            Colors.green,
            Colors.blue,
            Colors.pink,
            Colors.orange,
            Colors.purple,
            Colors.yellow,
          ],
        ),
      )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerTop,
    );
  }

  Widget _buildHeaderLetter(String letter, bool isStruck, BingoTheme theme) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          letter,
          style: TextStyle(
            // FIX: Use primaryTextColor
            color: theme.primaryTextColor,
            fontSize: 32,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        if (isStruck)
          Positioned.fill(
            child: Center(
              child: Container(
                height: 3,
                color: theme.strikeThroughColor,
              ),
            ),
          ),
      ],
    );
  }
}

class WinningLinePainter extends CustomPainter {
  final List<List<int>> winningLines;
  final Color lineColor;

  WinningLinePainter(this.winningLines, this.lineColor);

  @override
  void paint(Canvas canvas, Size size) {
    if (winningLines.isEmpty) return;

    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    double spacing = 4;
    double actualCellSize = (size.width - (spacing * 4)) / 5;

    for (var line in winningLines) {
      if (line.length != 5) continue;

      int firstIndex = line.first;
      int lastIndex = line.last;

      int firstRow = firstIndex ~/ 5;
      int firstCol = firstIndex % 5;
      int lastRow = lastIndex ~/ 5;
      int lastCol = lastIndex % 5;

      double startX = firstCol * (actualCellSize + spacing) + actualCellSize / 2;
      double startY = firstRow * (actualCellSize + spacing) + actualCellSize / 2;
      double endX = lastCol * (actualCellSize + spacing) + actualCellSize / 2;
      double endY = lastRow * (actualCellSize + spacing) + actualCellSize / 2;

      canvas.drawLine(
        Offset(startX, startY),
        Offset(endX, endY),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(WinningLinePainter oldDelegate) {
    return oldDelegate.winningLines != winningLines || oldDelegate.lineColor != lineColor;
  }
}

