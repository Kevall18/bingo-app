import 'package:bingo_app/src/controllers/multiplayer_controller.dart';
import 'package:bingo_app/src/models/room_model.dart';
import 'package:bingo_app/src/screens/waiting_room_screen.dart';
import 'package:bingo_app/src/utils/bingo_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FindGamesOnlineScreen extends ConsumerStatefulWidget {
  const FindGamesOnlineScreen({super.key});

  @override
  ConsumerState<FindGamesOnlineScreen> createState() =>
      _FindGamesOnlineScreenState();
}

class _FindGamesOnlineScreenState extends ConsumerState<FindGamesOnlineScreen> {
  void _changeTheme() {
    final currentTheme = ref.read(themeProvider);
    final currentIndex = bingoThemes.indexOf(currentTheme);
    final nextIndex = (currentIndex + 1) % bingoThemes.length;
    ref.read(themeProvider.notifier).state = bingoThemes[nextIndex];
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<void> _joinRoom(String roomId) async {
    final controller = ref.read(multiplayerControllerProvider.notifier);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final success = await controller.joinRoom(roomId);

      if (!mounted) return;

      if (success) {
        controller.listenToRoom(roomId);

        messenger.showSnackBar(
          const SnackBar(
            content: Text('Joined room successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );

        navigator.pushReplacement(
          MaterialPageRoute(
            builder: (context) => WaitingRoomScreen(roomId: roomId),
          ),
        );
      } else {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Failed to join room'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final fiveMinutesAgo = DateTime.now().subtract(const Duration(minutes: 5));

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
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_back,
                          color: theme.iconColor, size: 28),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Text(
                        'Find Games',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryTextColor,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.palette,
                          color: theme.iconColor, size: 28),
                      onPressed: _changeTheme,
                      tooltip: 'Change Theme',
                    ),
                  ],
                ),
              ),

              // Description
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'Join available games created in the last 5 minutes',
                  style: TextStyle(
                    fontSize: 16,
                    color: theme.secondaryTextColor,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: 24),

              // Available Rooms List
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('rooms')
                      .where('status', isEqualTo: 'waiting')
                      .where('isPrivate', isEqualTo: false)
                      .where('createdAt', isGreaterThan: fiveMinutesAgo)
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline,
                                color: theme.iconColor, size: 64),
                            const SizedBox(height: 16),
                            Text(
                              'Error loading rooms',
                              style: TextStyle(
                                color: theme.primaryTextColor,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              snapshot.error.toString(),
                              style: TextStyle(
                                color: theme.secondaryTextColor,
                                fontSize: 14,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      );
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(
                        child: CircularProgressIndicator(
                          color: theme.primaryTextColor,
                        ),
                      );
                    }

                    final rooms = snapshot.data?.docs ?? [];

                    if (rooms.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off,
                                color: theme.iconColor, size: 64),
                            const SizedBox(height: 16),
                            Text(
                              'No available rooms',
                              style: TextStyle(
                                color: theme.primaryTextColor,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Create a new room or check back later',
                              style: TextStyle(
                                color: theme.secondaryTextColor,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      itemCount: rooms.length,
                      itemBuilder: (context, index) {
                        final roomDoc = rooms[index];
                        final room = Room.fromFirestore(roomDoc);

                        return _buildRoomCard(theme, room);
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

  Widget _buildRoomCard(BingoTheme theme, Room room) {
    final isFull = room.players.length >= room.maxPlayers;
    final timeAgo = _getTimeAgo(room.createdAt);

    return Container(
      // ... (existing container styling)
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.black.withOpacity(0.3),
          width: 2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: isFull ? null : () => _joinRoom(room.roomId),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Room Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: theme.onlineButtonColor.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        room.roomId,
                        style: TextStyle(
                          color: theme.primaryTextColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.access_time,
                      color: theme.secondaryTextColor,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      timeAgo,
                      style: TextStyle(
                        color: theme.secondaryTextColor,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Host Info
                Row(
                  children: [
                    Icon(Icons.person, color: theme.iconColor, size: 20),
                    const SizedBox(width: 8),
                    // Use Expanded to prevent overflow from a very long host name
                    Expanded(
                      child: Text(
                        'Host: ${room.hostName}',
                        style: TextStyle(
                          color: theme.primaryTextColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis, // Add ellipsis
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // FIX: Game Stats Row - Use Flexible to prevent RenderFlex overflow
                Row(
                  children: [
                    // Flexible ensures the chip takes up its space but can shrink
                    Flexible(
                      child: _buildStatChip(
                        theme: theme,
                        icon: Icons.people,
                        label: '${room.players.length}/${room.maxPlayers}',
                        color: isFull ? Colors.red : theme.onlineButtonColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Flexible ensures the chip takes up its space but can shrink
                    Flexible(
                      child: _buildStatChip(
                        theme: theme,
                        icon: Icons.emoji_events,
                        label: room.gameRules,
                        color: theme.offlineButtonColor,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Join Button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: isFull ? null : () => _joinRoom(room.roomId),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isFull
                          ? Colors.grey
                          : theme.onlineButtonColor,
                      foregroundColor: theme.primaryTextColor,
                      disabledBackgroundColor: Colors.grey,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      isFull ? 'Room Full' : 'Join Room',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatChip({
    required BingoTheme theme,
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.5),
          width: 1,
        ),
      ),
      // Use Row for chip content
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: theme.primaryTextColor, size: 18),
          const SizedBox(width: 6),
          // Wrap text in Expanded/Flexible to ensure it constrains within the chip
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: theme.primaryTextColor,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis, // Handle long chip labels
            ),
          ),
        ],
      ),
    );
  }

  String _getTimeAgo(DateTime createdAt) {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }
}