// Updated BingoCellWidget without FREE cell
import 'package:flutter/material.dart';

class BingoCellWidget extends StatelessWidget {
  final int number;
  final bool isMarked;
  final VoidCallback onTap;

  const BingoCellWidget({
    super.key,
    required this.number,
    required this.isMarked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isMarked ? Colors.blue.shade200 : Colors.grey.shade200,
          border: Border.all(color: Colors.blue.shade800, width: 1.5),
          borderRadius: BorderRadius.circular(8.0),
        ),
        child: Stack(
          children: [
            Center(
              child: Text(
                number.toString(),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: isMarked ? Colors.blue.shade900 : Colors.black87,
                ),
              ),
            ),
            if (isMarked)
              Center(
                child: Icon(
                  Icons.close,
                  color: Colors.blue.shade900,
                  size: 32,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

