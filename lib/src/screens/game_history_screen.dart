import 'package:bingo_app/src/controllers/auth_controller.dart';
import 'package:bingo_app/src/utils/bingo_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class GameHistoryScreen extends ConsumerStatefulWidget {
  const GameHistoryScreen({super.key});

  @override
  ConsumerState<GameHistoryScreen> createState() => _GameHistoryScreenState();
}

class _GameHistoryScreenState extends ConsumerState<GameHistoryScreen> {
  void _changeTheme() {
    final currentTheme = ref.read(themeProvider);
    final currentIndex = bingoThemes.indexOf(currentTheme);
    final nextIndex = (currentIndex + 1) % bingoThemes.length;
    ref.read(themeProvider.notifier).state = bingoThemes[nextIndex];
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final user = ref.watch(authControllerProvider);

    if (user == null) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: theme.gradientColors,
            ),
          ),
          child: Center(
            child: Text(
              'Please sign in to view history',
              style: TextStyle(color: theme.primaryTextColor, fontSize: 18),
            ),
          ),
        ),
      );
    }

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
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back, color: theme.iconColor, size: 28),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Text(
                        'Game History',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryTextColor,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.palette, color: theme.iconColor, size: 28),
                      onPressed: _changeTheme,
                      tooltip: 'Change Theme',
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(user.uid)
                      .collection('game_history')
                      .orderBy('completedAt', descending: true)
                      .limit(50)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                          child: Text('Error loading history',
                              style: TextStyle(color: theme.primaryTextColor)));
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(
                          child: CircularProgressIndicator(color: theme.primaryTextColor));
                    }
                    final games = snapshot.data?.docs ?? [];
                    if (games.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.history, color: theme.iconColor, size: 64),
                            const SizedBox(height: 16),
                            Text(
                              'No games played yet',
                              style: TextStyle(
                                  color: theme.primaryTextColor,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Your game history will appear here',
                              style: TextStyle(color: theme.secondaryTextColor, fontSize: 16),
                            ),
                          ],
                        ),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      itemCount: games.length,
                      itemBuilder: (context, index) {
                        final gameData = games[index].data() as Map<String, dynamic>;
                        return _buildGameCard(theme, gameData, user.uid);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGameCard(BingoTheme theme, Map<String, dynamic> gameData, String currentUserId) {
    final isWinner = gameData['isWinner'] ?? false;
    final gameMode = gameData['gameMode'] ?? 'Unknown';
    final totalRounds = gameData['totalRounds'] ?? 0;
    final abandoned = gameData['abandoned'] ?? false;
    final completedAt = gameData['completedAt'] as Timestamp?;
    final dateStr = completedAt != null
        ? DateFormat('MMM dd, yyyy • hh:mm a').format(completedAt.toDate())
        : 'Unknown date';
    final players = (gameData['players'] as List<dynamic>?)
        ?.map((p) => p as Map<String, dynamic>)
        .toList() ??
        [];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isWinner ? Colors.green.withOpacity(0.5) : Colors.red.withOpacity(0.5),
          width: 2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _showGameDetails(theme, gameData, currentUserId),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: abandoned
                            ? Colors.grey.withOpacity(0.3)
                            : isWinner
                            ? Colors.green.withOpacity(0.3)
                            : Colors.red.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                              abandoned
                                  ? Icons.cancel
                                  : isWinner
                                  ? Icons.emoji_events
                                  : Icons.close,
                              color: theme.primaryTextColor,
                              size: 18),
                          const SizedBox(width: 6),
                          Text(
                            abandoned ? 'Abandoned' : isWinner ? 'Victory' : 'Defeat',
                            style: TextStyle(
                                color: theme.primaryTextColor,
                                fontSize: 14,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      gameMode,
                      style: TextStyle(color: theme.secondaryTextColor, fontSize: 14),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (!abandoned) _buildWinnersText(theme, gameData),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: players.map((player) {
                    return _buildPlayerChip(theme, player, currentUserId);
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // FIX: Replaced the Row with a Column to prevent overflow.
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.military_tech,
                            color: theme.secondaryTextColor, size: 16),
                        const SizedBox(width: 8),
                        Text('$totalRounds rounds',
                            style:
                            TextStyle(color: theme.secondaryTextColor, fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.access_time, color: theme.secondaryTextColor, size: 16),
                        const SizedBox(width: 8),
                        // Wrapped the date in an Expanded widget to allow it to wrap if necessary.
                        Expanded(
                          child: Text(dateStr,
                              style: TextStyle(
                                  color: theme.secondaryTextColor, fontSize: 14)),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

// REPLACE the old _buildWinnersText method with this new one.
  Widget _buildWinnersText(BingoTheme theme, Map<String, dynamic> gameData) {
    final winnersList = (gameData['winners'] as List<dynamic>?)
        ?.map((p) => p as Map<String, dynamic>)
        .toList();
    final singleWinnerId = gameData['winnerId'] as String?;
    final singleWinnerName = gameData['winnerName'] ?? 'Unknown';

    // Case 1: Multiple winners found
    if (winnersList != null && winnersList.isNotEmpty) {
      // FIX: Use async/await and explicitly type the map to return Future<String>.
      final futures = winnersList.map<Future<String>>((winner) async {
        final userId = winner['userId'] as String;
        final storedName = winner['userName'] ?? 'Unknown';
        try {
          final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
          if (doc.exists) {
            // Safely get the display name and fall back to the stored name.
            return (doc.data() as Map<String, dynamic>?)?['displayName'] as String? ?? storedName;
          }
          return storedName;
        } catch (e) {
          // In case of an error fetching a user, fall back to the stored name.
          print('Error fetching displayName for $userId: $e');
          return storedName;
        }
      }).toList();

      return FutureBuilder<List<String>>(
        future: Future.wait(futures),
        builder: (context, snapshot) {
          String textToShow = '...';
          String label = winnersList.length > 1 ? 'Winners' : 'Winner';

          if (snapshot.hasData) {
            textToShow = snapshot.data!.join(', ');
          } else if (snapshot.hasError) {
            textToShow = 'Error loading names';
          }

          return Text(
            '$label: $textToShow',
            style: TextStyle(
                color: theme.primaryTextColor,
                fontSize: 18,
                fontWeight: FontWeight.bold),
          );
        },
      );
    }

    // Case 2: Fallback to a single winner (no changes needed here)
    if (singleWinnerId != null) {
      return FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('users').doc(singleWinnerId).get(),
        builder: (context, snapshot) {
          String displayName = singleWinnerName;
          if (snapshot.connectionState == ConnectionState.waiting) {
            displayName = '...';
          } else if (snapshot.hasData && snapshot.data!.exists) {
            final data = snapshot.data!.data() as Map<String, dynamic>?;
            displayName = data?['displayName'] ?? singleWinnerName;
          }
          return Text(
            'Winner: $displayName',
            style: TextStyle(
                color: theme.primaryTextColor,
                fontSize: 18,
                fontWeight: FontWeight.bold),
          );
        },
      );
    }

    // Case 3: No winner info found (no changes needed here)
    return Text(
      'Winner: $singleWinnerName',
      style: TextStyle(
          color: theme.primaryTextColor,
          fontSize: 18,
          fontWeight: FontWeight.bold),
    );
  }
  Widget _buildPlayerChip(
      BingoTheme theme, Map<String, dynamic> playerData, String currentUserId) {
    // ... (This function remains the same as the previous version)
    final userId = playerData['userId'] as String;
    final storedUserName = playerData['userName'] ?? 'Unknown';
    final playerWins = playerData['finalWins'] ?? 0;
    final isCurrentPlayer = userId == currentUserId;
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
      builder: (context, snapshot) {
        String displayName = storedUserName;
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.hasData &&
            snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          displayName = data?['displayName'] ?? storedUserName;
        }
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isCurrentPlayer
                ? theme.onlineButtonColor.withOpacity(0.3)
                : Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: isCurrentPlayer
                ? Border.all(color: theme.onlineButtonColor, width: 1)
                : null,
          ),
          child: Text(
            '$displayName ($playerWins)',
            style: TextStyle(color: theme.primaryTextColor, fontSize: 12),
          ),
        );
      },
    );
  }

  void _showGameDetails(
      BingoTheme theme, Map<String, dynamic> gameData, String currentUserId) {
    final roundHistory = (gameData['roundHistory'] as List<dynamic>?)
        ?.map((r) => r as Map<String, dynamic>)
        .toList() ??
        [];

    showDialog(
        context: context,
        builder: (context) {
          // Determine a reasonable max height based on the screen size
          final screenHeight = MediaQuery.of(context).size.height;
          // Set max height to, for example, 60% of the screen height
          final maxHeight = screenHeight * 0.6;

          return AlertDialog(
            backgroundColor: theme.gradientColors.last,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                Icon(Icons.info_outline, color: theme.iconColor),
                const SizedBox(width: 8),
                // Ensure the title text is constrained within the Row
                Expanded(
                  child: Text(
                      'Game Details',
                      style: TextStyle(
                          color: theme.primaryTextColor,
                          // TextOverflow.ellipsis is good for a title in a Row
                          overflow: TextOverflow.ellipsis
                      )
                  ),
                ),
              ],
            ),
            // Use ConstrainedBox to set a maximum height for the content.
            // This is the key to preventing RenderFlex overflow.
            content: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: maxHeight, // Use the calculated max height
                minWidth: double.maxFinite, // Ensures full width
              ),
              child: Column(
                // mainAxisSize.min is fine here, as the ConstrainedBox limits the overall size
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Round History',
                    style: TextStyle(
                      color: theme.primaryTextColor,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (roundHistory.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20.0),
                      child: Center(
                        child: Text('No round data available',
                            style: TextStyle(color: theme.secondaryTextColor)),
                      ),
                    )
                  else
                  // Flexible will now take up the remaining space inside the constrained content area
                    Flexible(
                      child: ListView.builder(
                        // REMOVED: 'shrinkWrap: true' to work correctly with Flexible
                        itemCount: roundHistory.length,
                        itemBuilder: (context, index) {
                          final round = roundHistory[index];
                          // Defensive check for null or non-int
                          final roundNumber = (round['roundNumber'] as int?)?.toString() ?? (index + 1).toString();
                          final winnerName = round['winnerName'] ?? 'Unknown';

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: theme.onlineButtonColor,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '$roundNumber',
                                      style: TextStyle(
                                          color: theme.primaryTextColor,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // Expanded ensures the winnerName text handles long names
                                Expanded(
                                  child: Text(
                                    winnerName,
                                    style: TextStyle(
                                        color: theme.primaryTextColor, fontSize: 16),
                                    // Good practice to ensure long text doesn't overflow here too
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Icon(Icons.emoji_events, color: Colors.amber, size: 20),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text('Close', style: TextStyle(color: theme.primaryTextColor)),
              ),
            ],
          );
        }
    );
  }
}