
import 'package:flutter/material.dart';

import 'bingo_cell_widget.dart';

class BingoBoardWidget extends StatelessWidget {
  final List<List<int>> board;
  final List<List<bool>> markedCells;
  final Function(int row, int col) onCellTap;

  const BingoBoardWidget({
    super.key,
    required this.board,
    required this.markedCells,
    required this.onCellTap,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        crossAxisSpacing: 8.0,
        mainAxisSpacing: 8.0,
      ),
      itemCount: 25,
      itemBuilder: (context, index) {
        final row = index ~/ 5;
        final col = index % 5;
        return BingoCellWidget(
          number: board[row][col],
          isMarked: markedCells[row][col],
          onTap: () => onCellTap(row, col),
        );
      },
    );
  }
}