import 'package:riverpod/legacy.dart';

class SinglePlayerState {
  final List<List<int>> board;
  final List<List<bool>> markedCells;
  final bool hasBingo;
  final bool isBoardFilled;

  SinglePlayerState({
    required this.board,
    required this.markedCells,
    this.hasBingo = false,
    this.isBoardFilled = false,
  });

  SinglePlayerState copyWith({
    List<List<int>>? board,
    List<List<bool>>? markedCells,
    bool? hasBingo,
    bool? isBoardFilled,
  }) {
    return SinglePlayerState(
      board: board ?? this.board,
      markedCells: markedCells ?? this.markedCells,
      hasBingo: hasBingo ?? this.hasBingo,
      isBoardFilled: isBoardFilled ?? this.isBoardFilled,
    );
  }
}

class SinglePlayerController extends StateNotifier<SinglePlayerState> {
  SinglePlayerController() : super(SinglePlayerState(
    board: List.generate(5, (_) => List.generate(5, (_) => 0)),
    markedCells: List.generate(5, (_) => List.generate(5, (_) => false)),
  ));

  void fillBoard() {
    List<int> numbers = List.generate(75, (index) => index + 1)..shuffle();
    List<List<int>> newBoard = List.generate(5, (row) {
      return List.generate(5, (col) {
        if (row == 2 && col == 2) {
          return 0; // Center cell is FREE
        }
        return numbers.removeAt(0);
      });
    });

    List<List<bool>> newMarkedCells = List.generate(5, (row) {
      return List.generate(5, (col) {
        return (row == 2 && col == 2); // Center cell is marked by default
      });
    });

    state = state.copyWith(
      board: newBoard,
      markedCells: newMarkedCells,
      hasBingo: false,
      isBoardFilled: true,
    );
  }

  void toggleCell(int row, int col) {
    if (!state.isBoardFilled || state.hasBingo) return;

    List<List<bool>> newMarkedCells = List.of(state.markedCells.map((list) => List.of(list)));
    newMarkedCells[row][col] = !newMarkedCells[row][col];

    state = state.copyWith(markedCells: newMarkedCells);
    _checkBingo();
  }

  void _checkBingo() {
    bool bingo = false;
    // Check rows
    for (int i = 0; i < 5; i++) {
      if (state.markedCells[i].every((cell) => cell)) {
        bingo = true;
        break;
      }
    }
    if (bingo) {
      state = state.copyWith(hasBingo: true);
      return;
    }

    // Check columns
    for (int i = 0; i < 5; i++) {
      if (List.generate(5, (index) => state.markedCells[index][i]).every((cell) => cell)) {
        bingo = true;
        break;
      }
    }
    if (bingo) {
      state = state.copyWith(hasBingo: true);
      return;
    }

    // Check diagonals
    if (List.generate(5, (index) => state.markedCells[index][index]).every((cell) => cell)) {
      bingo = true;
    }
    if (bingo) {
      state = state.copyWith(hasBingo: true);
      return;
    }

    if (List.generate(5, (index) => state.markedCells[index][4 - index]).every((cell) => cell)) {
      bingo = true;
    }
    if (bingo) {
      state = state.copyWith(hasBingo: true);
      return;
    }
  }

  void resetGame() {
    state = SinglePlayerState(
      board: List.generate(5, (_) => List.generate(5, (_) => 0)),
      markedCells: List.generate(5, (_) => List.generate(5, (_) => false)),
      hasBingo: false,
      isBoardFilled: false,
    );
  }
}

final singlePlayerControllerProvider = StateNotifierProvider<SinglePlayerController, SinglePlayerState>(
    (ref) => SinglePlayerController());
