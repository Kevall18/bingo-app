import 'package:bingo_app/src/controllers/auth_controller.dart';
import 'package:bingo_app/src/controllers/multiplayer_state.dart';
import 'package:bingo_app/src/utils/bingo_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bingo_app/src/controllers/multiplayer_controller.dart';
import 'package:bingo_app/src/screens/waiting_room_screen.dart';
import 'find_games_online.dart';
import 'host_game_screen.dart';

class TwoPlayerLobbyScreen extends ConsumerStatefulWidget {
  const TwoPlayerLobbyScreen({super.key});

  @override
  ConsumerState<TwoPlayerLobbyScreen> createState() =>
      _TwoPlayerLobbyScreenState();
}

class _TwoPlayerLobbyScreenState extends ConsumerState<TwoPlayerLobbyScreen> {
  final TextEditingController _gameCodeController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();

  @override
  void dispose() {
    _gameCodeController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showUsernameDialog() {
    final theme = ref.read(themeProvider);
    final authNotifier = ref.read(authControllerProvider.notifier);
    _usernameController.text =
        ref.read(authControllerProvider)?.displayName ?? '';

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.gradientColors.last,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Change Username',
          style: TextStyle(
            color: theme.primaryTextColor,
            fontSize: isSmallScreen ? 18 : 20,
          ),
        ),
        content: TextField(
          controller: _usernameController,
          style: TextStyle(
            color: theme.primaryTextColor,
            fontSize: isSmallScreen ? 14 : 16,
          ),
          decoration: InputDecoration(
            hintText: 'Enter username',
            hintStyle: TextStyle(color: theme.secondaryTextColor),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: theme.secondaryTextColor),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: theme.primaryTextColor),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: theme.primaryTextColor,
                fontSize: isSmallScreen ? 14 : 16,
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              if (_usernameController.text.isNotEmpty) {
                try {
                  await authNotifier.updateDisplayName(_usernameController.text);
                } catch (e) {
                  _showError("Failed to update username. Please try again.");
                }
              }
              if (mounted) navigator.pop();
            },
            child: Text(
              'OK',
              style: TextStyle(
                color: theme.primaryTextColor,
                fontSize: isSmallScreen ? 14 : 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _changeTheme() {
    final currentTheme = ref.read(themeProvider);
    final currentIndex = bingoThemes.indexOf(currentTheme);
    final nextIndex = (currentIndex + 1) % bingoThemes.length;
    ref.read(themeProvider.notifier).state = bingoThemes[nextIndex];
  }

  void _showEnterGameCodeDialog() {
    final theme = ref.read(themeProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;
    final isMediumScreen = screenWidth >= 360 && screenWidth < 600;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: theme.offlineButtonColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(isSmallScreen ? 16 : 24),
          ),
          contentPadding: EdgeInsets.all(isSmallScreen ? 20 : (isMediumScreen ? 24 : 32)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Enter Game Code',
                style: TextStyle(
                  fontSize: isSmallScreen ? 20 : (isMediumScreen ? 22 : 24),
                  fontWeight: FontWeight.w600,
                  color: theme.primaryTextColor,
                ),
              ),
              SizedBox(height: isSmallScreen ? 16 : 24),
              TextField(
                controller: _gameCodeController,
                textCapitalization: TextCapitalization.characters,
                maxLength: 6,
                style: TextStyle(
                  color: theme.primaryTextColor,
                  fontSize: isSmallScreen ? 18 : (isMediumScreen ? 20 : 24),
                  fontWeight: FontWeight.bold,
                  letterSpacing: isSmallScreen ? 2 : 4,
                ),
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.2),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  counterText: '',
                  hintText: 'ABC123',
                  hintStyle: TextStyle(
                    color: theme.secondaryTextColor.withOpacity(0.5),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    vertical: isSmallScreen ? 14 : 20,
                    horizontal: isSmallScreen ? 12 : 16,
                  ),
                ),
              ),
              SizedBox(height: isSmallScreen ? 16 : 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () {
                        _gameCodeController.clear();
                        Navigator.of(context).pop();
                      },
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: theme.primaryTextColor,
                          fontSize: isSmallScreen ? 15 : 18,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: isSmallScreen ? 8 : 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        final roomCode = _gameCodeController.text.trim().toUpperCase();

                        if (roomCode.isEmpty) {
                          _showError('Please enter a game code');
                          return;
                        }

                        if (roomCode.length != 6) {
                          _showError('Room code must be 6 characters');
                          return;
                        }

                        final navigator = Navigator.of(context, rootNavigator: true);
                        final messenger = ScaffoldMessenger.of(context);

                        Navigator.of(context).pop();

                        final controller = ref.read(multiplayerControllerProvider.notifier);

                        try {
                          final success = await controller.joinRoom(roomCode);

                          if (!mounted) return;

                          if (success) {
                            controller.listenToRoom(roomCode);

                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('Joined room successfully!'),
                                backgroundColor: Colors.green,
                                duration: Duration(seconds: 2),
                              ),
                            );

                            navigator.push(
                              MaterialPageRoute(
                                builder: (context) => WaitingRoomScreen(roomId: roomCode),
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

                        _gameCodeController.clear();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.offlineButtonColor.withOpacity(0.8),
                        foregroundColor: theme.primaryTextColor,
                        padding: EdgeInsets.symmetric(
                          horizontal: isSmallScreen ? 16 : 24,
                          vertical: isSmallScreen ? 12 : 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(isSmallScreen ? 16 : 24),
                        ),
                      ),
                      child: Text(
                        'Join',
                        style: TextStyle(
                          fontSize: isSmallScreen ? 15 : 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final multiplayerState = ref.watch(multiplayerControllerProvider);
    final theme = ref.watch(themeProvider);
    final appUser = ref.watch(authControllerProvider);

    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenWidth < 360;
    final isMediumScreen = screenWidth >= 360 && screenWidth < 600;
    final isLargeScreen = screenWidth >= 600;

    ref.listen<MultiplayerState>(multiplayerControllerProvider, (previous, next) {
      if (next.error != null && next.error != previous?.error) {
        _showError(next.error!);
      }
    });

    final titleSize = isSmallScreen ? 20.0 : (isMediumScreen ? 24.0 : 28.0);
    final usernameSize = isSmallScreen ? 24.0 : (isMediumScreen ? 28.0 : 32.0);
    final horizontalPadding = isLargeScreen ? 48.0 : (isMediumScreen ? 32.0 : 24.0);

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
              final maxWidth = constraints.maxWidth > 600 ? 600.0 : constraints.maxWidth;

              return Center(
                child: Container(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Column(
                    children: [
                      // Header
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: isSmallScreen ? 12 : 16,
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
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                            Expanded(
                              child: Text(
                                'Online Multiplayer',
                                style: TextStyle(
                                  fontSize: titleSize,
                                  fontWeight: FontWeight.bold,
                                  color: theme.primaryTextColor,
                                ),
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.palette,
                                color: theme.iconColor,
                                size: isSmallScreen ? 24 : 28,
                              ),
                              onPressed: _changeTheme,
                              tooltip: 'Change Theme',
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: isSmallScreen ? 12 : 20),

                      // Username Section
                      GestureDetector(
                        onTap: _showUsernameDialog,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  appUser?.displayName ?? 'Anonymous',
                                  style: TextStyle(
                                    fontSize: usernameSize,
                                    fontWeight: FontWeight.w600,
                                    color: theme.primaryTextColor,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              SizedBox(width: isSmallScreen ? 8 : 12),
                              Icon(
                                Icons.edit,
                                color: theme.iconColor,
                                size: isSmallScreen ? 22 : 28,
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Main Buttons
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _buildMainButton(
                                  context,
                                  text: 'Enter Game Code',
                                  color: theme.offlineButtonColor,
                                  onPressed: multiplayerState.isLoading
                                      ? null
                                      : _showEnterGameCodeDialog,
                                  isLoading: false,
                                  isSmallScreen: isSmallScreen,
                                  isMediumScreen: isMediumScreen,
                                ),
                                SizedBox(height: isSmallScreen ? 16 : 24),
                                _buildMainButton(
                                  context,
                                  text: 'Host A Game',
                                  color: theme.onlineButtonColor,
                                  onPressed: multiplayerState.isLoading
                                      ? null
                                      : () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (context) => const HostGameScreen(),
                                      ),
                                    );
                                  },
                                  isLoading: multiplayerState.isLoading,
                                  isSmallScreen: isSmallScreen,
                                  isMediumScreen: isMediumScreen,
                                ),
                                SizedBox(height: isSmallScreen ? 16 : 24),
                                _buildMainButton(
                                  context,
                                  text: 'Find Games Online',
                                  color: const Color(0xFF4C1D95),
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (context) => const FindGamesOnlineScreen(),
                                      ),
                                    );
                                  },
                                  isLoading: false,
                                  isSmallScreen: isSmallScreen,
                                  isMediumScreen: isMediumScreen,
                                ),
                              ],
                            ),
                          ),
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

  Widget _buildMainButton(
      BuildContext context, {
        required String text,
        required Color color,
        required VoidCallback? onPressed,
        required bool isLoading,
        required bool isSmallScreen,
        required bool isMediumScreen,
      }) {
    final theme = ref.watch(themeProvider);
    final buttonHeight = isSmallScreen ? 60.0 : (isMediumScreen ? 70.0 : 80.0);
    final fontSize = isSmallScreen ? 18.0 : (isMediumScreen ? 20.0 : 24.0);

    return Container(
      width: double.infinity,
      height: buttonHeight,
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: isSmallScreen ? 8 : 12,
            offset: Offset(0, isSmallScreen ? 4 : 6),
          ),
        ],
        borderRadius: BorderRadius.circular(isSmallScreen ? 16 : 24),
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: theme.primaryTextColor,
          disabledBackgroundColor: Colors.grey.withOpacity(0.6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(isSmallScreen ? 16 : 24),
          ),
          elevation: 0,
          padding: EdgeInsets.symmetric(
            horizontal: isSmallScreen ? 20 : 32,
          ),
        ),
        child: isLoading
            ? SizedBox(
          width: isSmallScreen ? 20 : 24,
          height: isSmallScreen ? 20 : 24,
          child: const CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2.5,
          ),
        )
            : FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}