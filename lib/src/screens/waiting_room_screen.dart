import 'package:bingo_app/src/controllers/multiplayer_controller.dart';
import 'package:bingo_app/src/controllers/multiplayer_state.dart';
import 'package:bingo_app/src/models/room_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bingo_app/src/utils/bingo_theme.dart';

import 'fill_board_screen.dart';

class WaitingRoomScreen extends ConsumerWidget {
  final String roomId;

  const WaitingRoomScreen({super.key, required this.roomId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeProvider);
    final multiplayerState = ref.watch(multiplayerControllerProvider);
    final controller = ref.read(multiplayerControllerProvider.notifier);

    final room = multiplayerState.room;
    final currentUserId = multiplayerState.currentUserId;

    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenWidth < 360;
    final isMediumScreen = screenWidth >= 360 && screenWidth < 600;
    final isLargeScreen = screenWidth >= 600;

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

    // Navigate to fill board screen when status changes OR handle being kicked
    ref.listen<MultiplayerState>(multiplayerControllerProvider, (previous, next) {
      // Check if user was kicked (error message indicates kick)
      if (next.error != null &&
          next.error!.contains("removed from the room")) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.error!),
            backgroundColor: Colors.red[700],
            duration: const Duration(seconds: 3),
          ),
        );
        Navigator.of(context).pop();
        return;
      }

      // Navigate to fill board screen
      if (next.room?.status == RoomStatus.fillBoard &&
          previous?.room?.status != RoomStatus.fillBoard) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => FillBoardScreen(roomId: roomId),
          ),
        );
      }
    });

    final isHost = room.hostId == currentUserId;
    final canStartGame = room.players.length >= 2;

    // Responsive sizing
    final titleSize = isSmallScreen ? 20.0 : (isMediumScreen ? 24.0 : 28.0);
    final roomCodeSize = isSmallScreen ? 20.0 : (isMediumScreen ? 24.0 : 28.0);
    final horizontalPadding = isLargeScreen ? 32.0 : (isMediumScreen ? 20.0 : 16.0);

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
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = constraints.maxWidth > 800 ? 800.0 : constraints.maxWidth;

              return Center(
                child: Container(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Column(
                    children: [
                      // Header
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPadding,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              icon: Icon(
                                Icons.arrow_back,
                                color: theme.iconColor,
                                size: isSmallScreen ? 24 : 28,
                              ),
                              onPressed: () {
                                controller.leaveRoom(roomId);
                                Navigator.of(context).pop();
                              },
                            ),
                            Expanded(
                              child: Text(
                                'Waiting Room',
                                style: TextStyle(
                                  fontSize: titleSize,
                                  fontWeight: FontWeight.bold,
                                  color: theme.primaryTextColor,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            SizedBox(width: isSmallScreen ? 40 : 48),
                          ],
                        ),
                      ),

                      // Room Code
                      Container(
                        margin: EdgeInsets.symmetric(
                          horizontal: horizontalPadding,
                          vertical: isSmallScreen ? 8 : 12,
                        ),
                        padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.black.withOpacity(0.3),
                            width: 2,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Room Code',
                              style: TextStyle(
                                fontSize: isSmallScreen ? 12 : 14,
                                color: theme.secondaryTextColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: isSmallScreen ? 4 : 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: SelectableText(
                                      roomId,
                                      style: TextStyle(
                                        fontSize: roomCodeSize,
                                        fontWeight: FontWeight.bold,
                                        color: theme.primaryTextColor,
                                        letterSpacing: isSmallScreen ? 2 : 3,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: isSmallScreen ? 6 : 8),
                                IconButton(
                                  icon: Icon(
                                    Icons.copy,
                                    color: theme.iconColor,
                                    size: isSmallScreen ? 18 : 22,
                                  ),
                                  padding: EdgeInsets.all(isSmallScreen ? 4 : 8),
                                  constraints: const BoxConstraints(),
                                  onPressed: () {
                                    Clipboard.setData(ClipboardData(text: roomId));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: const Text('Room code copied!'),
                                        backgroundColor: theme.onlineButtonColor,
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                  tooltip: 'Copy room code',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Game Info Cards
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                        child: Row(
                          children: [
                            Expanded(
                              child: _buildInfoCard(
                                theme: theme,
                                icon: Icons.people,
                                label: 'Players',
                                value: '${room.players.length}/${room.maxPlayers}',
                                isSmallScreen: isSmallScreen,
                              ),
                            ),
                            SizedBox(width: isSmallScreen ? 8 : 12),
                            Expanded(
                              child: _buildInfoCard(
                                theme: theme,
                                icon: Icons.emoji_events,
                                label: 'Mode',
                                value: room.gameRules,
                                isSmallScreen: isSmallScreen,
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: isSmallScreen ? 12 : 16),

                      // Players List - Takes more space and shows scroll hint
                      Expanded(
                        child: Container(
                          margin: EdgeInsets.symmetric(horizontal: horizontalPadding),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.black.withOpacity(0.3),
                              width: 2,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Players in Room',
                                      style: TextStyle(
                                        fontSize: isSmallScreen ? 16 : 18,
                                        fontWeight: FontWeight.bold,
                                        color: theme.primaryTextColor,
                                      ),
                                    ),
                                    if (room.players.length > 3)
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.arrow_downward,
                                            size: 16,
                                            color: theme.secondaryTextColor,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Scroll',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: theme.secondaryTextColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                              Divider(
                                height: 1,
                                thickness: 1,
                                color: Colors.white.withOpacity(0.2),
                              ),
                              Expanded(
                                child: ListView.separated(
                                  padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
                                  itemCount: room.players.length,
                                  separatorBuilder: (context, index) =>
                                      SizedBox(height: isSmallScreen ? 8 : 10),
                                  itemBuilder: (context, index) {
                                    final player = room.players[index];
                                    final isCurrentUser = player.userId == currentUserId;
                                    final isRoomHost = player.userId == room.hostId;
                                    final canKick = isHost && !isCurrentUser;

                                    return Container(
                                      padding: EdgeInsets.all(isSmallScreen ? 10 : 12),
                                      decoration: BoxDecoration(
                                        color: isCurrentUser
                                            ? theme.onlineButtonColor.withOpacity(0.3)
                                            : Colors.white.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: isCurrentUser
                                              ? theme.onlineButtonColor
                                              : Colors.transparent,
                                          width: 2,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: theme.onlineButtonColor,
                                            radius: isSmallScreen ? 18 : 20,
                                            child: Text(
                                              player.userName[0].toUpperCase(),
                                              style: TextStyle(
                                                color: theme.primaryTextColor,
                                                fontWeight: FontWeight.bold,
                                                fontSize: isSmallScreen ? 14 : 16,
                                              ),
                                            ),
                                          ),
                                          SizedBox(width: isSmallScreen ? 10 : 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  player.userName,
                                                  style: TextStyle(
                                                    fontSize: isSmallScreen ? 14 : 15,
                                                    fontWeight: FontWeight.bold,
                                                    color: theme.primaryTextColor,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                if (isRoomHost)
                                                  Text(
                                                    'Host',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: theme.secondaryTextColor,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          if (isCurrentUser)
                                            Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: isSmallScreen ? 8 : 10,
                                                vertical: isSmallScreen ? 4 : 5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: theme.onlineButtonColor,
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                'You',
                                                style: TextStyle(
                                                  color: theme.primaryTextColor,
                                                  fontSize: isSmallScreen ? 11 : 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          if (canKick)
                                            PopupMenuButton<String>(
                                              icon: Icon(
                                                Icons.more_vert,
                                                color: theme.iconColor,
                                                size: isSmallScreen ? 18 : 20,
                                              ),
                                              padding: EdgeInsets.zero,
                                              itemBuilder: (context) => [
                                                PopupMenuItem<String>(
                                                  value: 'kick',
                                                  child: Row(
                                                    children: [
                                                      Icon(
                                                        Icons.person_remove,
                                                        color: Colors.red[400],
                                                        size: 20,
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Text(
                                                        'Kick Player',
                                                        style: TextStyle(
                                                          color: Colors.red[400],
                                                          fontWeight: FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                              onSelected: (value) {
                                                if (value == 'kick') {
                                                  _showKickConfirmationDialog(
                                                    context,
                                                    theme,
                                                    player.userName,
                                                        () {
                                                      controller.kickPlayer(roomId, player.userId);
                                                      Navigator.of(context).pop();
                                                    },
                                                  );
                                                }
                                              },
                                            ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Bottom section - Start Game Button or Waiting Message
                      Container(
                        padding: EdgeInsets.all(horizontalPadding),
                        child: isHost
                            ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!canStartGame)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  'Waiting for at least 2 players...',
                                  style: TextStyle(
                                    color: theme.secondaryTextColor,
                                    fontSize: isSmallScreen ? 12 : 13,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            SizedBox(
                              width: double.infinity,
                              height: isSmallScreen ? 48 : (isMediumScreen ? 52 : 56),
                              child: ElevatedButton(
                                onPressed: canStartGame
                                    ? () => controller.moveToFillBoardPhase(roomId)
                                    : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: theme.onlineButtonColor,
                                  foregroundColor: theme.primaryTextColor,
                                  disabledBackgroundColor: Colors.grey.withOpacity(0.5),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(28),
                                  ),
                                  elevation: 5,
                                ),
                                child: Text(
                                  'Start Game',
                                  style: TextStyle(
                                    fontSize: isSmallScreen ? 16 : 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                            : Text(
                          'Waiting for host to start the game...',
                          style: TextStyle(
                            color: theme.secondaryTextColor,
                            fontSize: isSmallScreen ? 13 : 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required BingoTheme theme,
    required IconData icon,
    required String label,
    required String value,
    required bool isSmallScreen,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 8 : 12,
        vertical: isSmallScreen ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.black.withOpacity(0.3),
          width: 2,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: theme.iconColor,
            size: isSmallScreen ? 20 : 24,
          ),
          SizedBox(height: isSmallScreen ? 4 : 6),
          Text(
            label,
            style: TextStyle(
              fontSize: isSmallScreen ? 11 : 12,
              color: theme.secondaryTextColor,
            ),
          ),
          SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: isSmallScreen ? 14 : 16,
                fontWeight: FontWeight.bold,
                color: theme.primaryTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showKickConfirmationDialog(
      BuildContext context,
      BingoTheme theme,
      String playerName,
      VoidCallback onConfirm,
      ) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange[700], size: 28),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Kick Player',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to kick "$playerName" from the room?',
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black87,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: onConfirm,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[400],
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: const Text(
                'Kick',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}