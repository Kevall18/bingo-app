import 'package:flutter/material.dart';
import 'package:riverpod/legacy.dart';

// 1. Enhanced BingoTheme class to handle colors for all screens
class BingoTheme {
  // --- Universal ---
  final String name;
  final List<Color> gradientColors;
  final Color primaryTextColor; // For "BINGO", header letters, cell numbers
  final Color secondaryTextColor; // For "Welcome", "Privacy Policy"
  final Color iconColor; // For header icons

  // --- Home Screen Buttons ---
  final Color offlineButtonColor;
  final Color onlineButtonColor;

  // --- Shared/Utility Buttons & Elements ---
  final Color utilityButtonBgColor; // For "Sound Off", "Restart", status messages
  final Color utilityButtonFgColor;

  // --- Game Screen Specific ---
  final Color unmarkedCellColor;
  final Color markedCellColor;
  final Color strikeThroughColor;
  final Color accentButtonBgColor; // For "Fill Board Randomly"
  final Color accentButtonFgColor;

  const BingoTheme({
    required this.name,
    required this.gradientColors,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.iconColor,
    required this.offlineButtonColor,
    required this.onlineButtonColor,
    required this.utilityButtonBgColor,
    required this.utilityButtonFgColor,
    required this.unmarkedCellColor,
    required this.markedCellColor,
    required this.strikeThroughColor,
    required this.accentButtonBgColor,
    required this.accentButtonFgColor,
  });
}

// 2. A list of predefined themes for the whole app
final List<BingoTheme> bingoThemes = [
  // Theme 1: Original Purple
  const BingoTheme(
    name: 'Classic Purple',
    gradientColors: [Color(0xFF8B5CF6), Color(0xFF7C3AED)],
    primaryTextColor: Colors.white,
    secondaryTextColor: Colors.white70,
    iconColor: Colors.white,
    offlineButtonColor: Color(0xFF06B6D4), // Cyan
    onlineButtonColor: Color(0xFF10B981), // Green
    utilityButtonBgColor: Color(0x4D7C3AED), // Transparent purple
    utilityButtonFgColor: Colors.white,
    // Game screen colors
    unmarkedCellColor: Colors.black87,
    markedCellColor: Color(0xFF9333EA),
    strikeThroughColor: Colors.white,
    accentButtonBgColor: Color(0xFFEAB308),
    accentButtonFgColor: Colors.black,
  ),
  // Theme 2: Forest Green
  const BingoTheme(
    name: 'Forest',
    gradientColors: [Color(0xFF166534), Color(0xFF14532D)],
    primaryTextColor: Colors.white,
    secondaryTextColor: Colors.white70,
    iconColor: Colors.white,
    offlineButtonColor: Color(0xFFF59E0B), // Amber
    onlineButtonColor: Color(0xFFD97706), // Darker Amber
    utilityButtonBgColor: Color(0x4D052E16), // Transparent green
    utilityButtonFgColor: Colors.white,
    // Game screen colors
    unmarkedCellColor: Color(0xFF422006),
    markedCellColor: Color(0xFFFBBF24),
    strikeThroughColor: Colors.white,
    accentButtonBgColor: Color(0xFFFBBF24),
    accentButtonFgColor: Color(0xFF422006),
  ),
  // Theme 3: Midnight Blue
  const BingoTheme(
    name: 'Midnight',
    gradientColors: [Color(0xFF1E3A8A), Color(0xFF0C1D4D)],
    primaryTextColor: Colors.white,
    secondaryTextColor: Colors.white70,
    iconColor: Colors.white,
    offlineButtonColor: Color(0xFFEA580C), // Orange
    onlineButtonColor: Color(0xFFDB2777), // Pink
    utilityButtonBgColor: Color(0x4D1E293B), // Transparent blue-gray
    utilityButtonFgColor: Colors.white,
    // Game screen colors
    unmarkedCellColor: Color(0xFF374151),
    markedCellColor: Color(0xFF38BDF8),
    strikeThroughColor: Colors.white,
    accentButtonBgColor: Color(0xFF38BDF8),
    accentButtonFgColor: Colors.black,
  ),
  // Theme 4: Slate Gray
  const BingoTheme(
    name: 'Slate',
    gradientColors: [Color(0xFF475569), Color(0xFF334155)],
    primaryTextColor: Colors.white,
    secondaryTextColor: Colors.white70,
    iconColor: Colors.white,
    offlineButtonColor: Color(0xFF64748B), // Gray
    onlineButtonColor: Color(0xFF3B82F6), // Blue
    utilityButtonBgColor: Color(0x4D1E293B), // Transparent slate
    utilityButtonFgColor: Colors.white,
    // Game screen colors
    unmarkedCellColor: Color(0xFF1E293B),
    markedCellColor: Color(0xFF94A3B8),
    strikeThroughColor: Colors.white,
    accentButtonBgColor: Color(0xFF60A5FA),
    accentButtonFgColor: Colors.black,
  ),
  // Theme 5: Emerald
  const BingoTheme(
    name: 'Emerald',
    gradientColors: [Color(0xFF059669), Color(0xFF047857)],
    primaryTextColor: Colors.white,
    secondaryTextColor: Colors.white70,
    iconColor: Colors.white,
    offlineButtonColor: Color(0xFF10B981), // Green
    onlineButtonColor: Color(0xFF14B8A6), // Teal
    utilityButtonBgColor: Color(0x4D022C22), // Transparent emerald
    utilityButtonFgColor: Colors.white,
    // Game screen colors
    unmarkedCellColor: Color(0xFF064E3B),
    markedCellColor: Color(0xFF34D399),
    strikeThroughColor: Colors.white,
    accentButtonBgColor: Color(0xFF34D399),
    accentButtonFgColor: Color(0xFF064E3B),
  ),
];

// 3. The Riverpod provider that allows the entire app to access and change the theme
final themeProvider = StateProvider<BingoTheme>((ref) {
  return bingoThemes[0]; // Start with the first theme
});