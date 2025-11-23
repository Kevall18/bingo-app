import 'dart:math';

/// The number of completed lines required to win a round.
const int REQUIRED_LINES_FOR_BINGO = 5;

/// Parses the required wins from a game rule string like "Best of 5".
int parseRequiredWins(String gameRules) {
  final match = RegExp(r'Best of (\d+)', caseSensitive: false).firstMatch(gameRules);
  if (match != null) {
    final total = int.parse(match.group(1)!);
    return (total / 2).ceil();
  }
  return 2; // Default required wins
}

/// Generates a random 6-character alphanumeric room code.
String generateRoomCode() {
  const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  final random = Random();
  return String.fromCharCodes(
    Iterable.generate(6, (_) => chars.codeUnitAt(random.nextInt(chars.length))),
  );
}

/// Counts the number of completed lines (rows, columns, diagonals) on a board.
int countCompletedLines(List<List<bool>> markedCells) {
  int count = 0;
  // Check rows
  for (int row = 0; row < 5; row++) {
    if (markedCells[row].every((cell) => cell)) count++;
  }
  // Check columns
  for (int col = 0; col < 5; col++) {
    if (List.generate(5, (row) => markedCells[row][col]).every((cell) => cell)) count++;
  }
  // Check diagonals
  if (List.generate(5, (i) => markedCells[i][i]).every((cell) => cell)) count++;
  if (List.generate(5, (i) => markedCells[i][4 - i]).every((cell) => cell)) count++;
  return count;
}

/// Checks if the board has met the condition for a bingo.
bool checkBingo(List<List<bool>> markedCells) {
  return countCompletedLines(markedCells) >= REQUIRED_LINES_FOR_BINGO;
}