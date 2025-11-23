import 'package:bingo_app/src/screens/waiting_room_screen.dart';
import 'package:bingo_app/src/utils/bingo_theme.dart' show BingoTheme, themeProvider;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bingo_app/src/controllers/multiplayer_controller.dart';

class HostGameScreen extends ConsumerStatefulWidget {
  const HostGameScreen({super.key});

  @override
  ConsumerState<HostGameScreen> createState() => _HostGameScreenState();
}

class _HostGameScreenState extends ConsumerState<HostGameScreen> {
  int _maxPlayers = 2;
  String _gameRules = 'Best Of 1';
  bool _isPrivate = false;

  final List<String> _gameRulesOptions = [
    for (int i = 1; i <= 15; i += 2) 'Best Of $i'
  ];

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<void> _hostGame() async {
    final controller = ref.read(multiplayerControllerProvider.notifier);

    try {
      String? roomId = await controller.createRoom(
        maxPlayers: _maxPlayers,
        gameRules: _gameRules,
        isPrivate: _isPrivate,
      );

      if (roomId != null && roomId.isNotEmpty && mounted) {
        controller.listenToRoom(roomId);

        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => WaitingRoomScreen(roomId: roomId),
          ),
        );
      } else {
        _showError('Failed to create room');
      }
    } catch (e) {
      _showError(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final multiplayerState = ref.watch(multiplayerControllerProvider);

    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;
    final isMediumScreen = screenWidth >= 360 && screenWidth < 600;
    final isLargeScreen = screenWidth >= 600;

    final titleSize = isSmallScreen ? 20.0 : (isMediumScreen ? 24.0 : 28.0);
    final horizontalPadding = isLargeScreen ? 32.0 : (isMediumScreen ? 24.0 : 20.0);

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
              final maxWidth = constraints.maxWidth > 700 ? 700.0 : constraints.maxWidth;

              return Center(
                child: Container(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Column(
                    children: [
                      // App Bar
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
                                'Host A Game',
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

                      // Scrollable content area
                      Expanded(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPadding,
                            vertical: isSmallScreen ? 12 : 16,
                          ),
                          child: Column(
                            children: [
                              // Max Number of Players
                              _buildOptionCard(
                                theme: theme,
                                title: 'Max Number Of Players',
                                isSmallScreen: isSmallScreen,
                                isMediumScreen: isMediumScreen,
                                child: _buildDropdownButton(
                                  theme: theme,
                                  value: _maxPlayers.toString(),
                                  items: ['2', '3', '4', '5', '6'],
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() {
                                        _maxPlayers = int.parse(value);
                                      });
                                    }
                                  },
                                  isSmallScreen: isSmallScreen,
                                  isMediumScreen: isMediumScreen,
                                ),
                              ),
                              SizedBox(height: isSmallScreen ? 16 : 24),

                              // Game Rules
                              _buildOptionCard(
                                theme: theme,
                                title: 'Game Rules',
                                isSmallScreen: isSmallScreen,
                                isMediumScreen: isMediumScreen,
                                child: _buildDropdownButton(
                                  theme: theme,
                                  value: _gameRules,
                                  items: _gameRulesOptions,
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() {
                                        _gameRules = value;
                                      });
                                    }
                                  },
                                  isSmallScreen: isSmallScreen,
                                  isMediumScreen: isMediumScreen,
                                ),
                              ),
                              SizedBox(height: isSmallScreen ? 16 : 24),

                              // Private Game Toggle
                              _buildOptionCard(
                                theme: theme,
                                title: 'Private Game',
                                subtitle: '(Game will not be listed for players)',
                                isSmallScreen: isSmallScreen,
                                isMediumScreen: isMediumScreen,
                                child: Transform.scale(
                                  scale: isSmallScreen ? 0.9 : 1.0,
                                  child: Switch(
                                    value: _isPrivate,
                                    onChanged: (value) {
                                      setState(() {
                                        _isPrivate = value;
                                      });
                                    },
                                    activeColor: theme.onlineButtonColor,
                                    activeTrackColor: theme.onlineButtonColor.withOpacity(0.5),
                                    inactiveThumbColor: Colors.grey,
                                    inactiveTrackColor: Colors.grey.withOpacity(0.3),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Host Button
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          isSmallScreen ? 12 : 16,
                          horizontalPadding,
                          isSmallScreen ? 20 : 32,
                        ),
                        child: Container(
                          width: double.infinity,
                          height: isSmallScreen ? 60.0 : (isMediumScreen ? 70.0 : 80.0),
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
                            onPressed: multiplayerState.isLoading ? null : _hostGame,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.onlineButtonColor,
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
                            child: multiplayerState.isLoading
                                ? SizedBox(
                              width: isSmallScreen ? 20 : 24,
                              height: isSmallScreen ? 20 : 24,
                              child: const CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                                : Text(
                              'Host',
                              style: TextStyle(
                                fontSize: isSmallScreen ? 24.0 : (isMediumScreen ? 28.0 : 32.0),
                                fontWeight: FontWeight.w600,
                                color: theme.primaryTextColor,
                              ),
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

  Widget _buildOptionCard({
    required BingoTheme theme,
    required String title,
    String? subtitle,
    required Widget child,
    required bool isSmallScreen,
    required bool isMediumScreen,
  }) {
    final titleSize = isSmallScreen ? 16.0 : (isMediumScreen ? 18.0 : 20.0);
    final subtitleSize = isSmallScreen ? 11.0 : 12.0;
    final cardPadding = isSmallScreen ? 16.0 : (isMediumScreen ? 20.0 : 24.0);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(cardPadding),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(isSmallScreen ? 16 : 24),
        border: Border.all(
          color: Colors.black.withOpacity(0.3),
          width: 2,
        ),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: titleSize,
              fontWeight: FontWeight.w600,
              color: theme.primaryTextColor,
            ),
            textAlign: TextAlign.center,
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: subtitleSize,
                color: theme.secondaryTextColor,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          SizedBox(height: isSmallScreen ? 12 : 16),
          child,
        ],
      ),
    );
  }

  Widget _buildDropdownButton({
    required BingoTheme theme,
    required String value,
    required List<String> items,
    required void Function(String?) onChanged,
    required bool isSmallScreen,
    required bool isMediumScreen,
  }) {
    final fontSize = isSmallScreen ? 18.0 : (isMediumScreen ? 20.0 : 24.0);
    final horizontalPadding = isSmallScreen ? 16.0 : 24.0;
    final verticalPadding = isSmallScreen ? 6.0 : 8.0;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: verticalPadding,
      ),
      decoration: BoxDecoration(
        color: theme.gradientColors[1].withOpacity(0.5),
        borderRadius: BorderRadius.circular(isSmallScreen ? 24 : 32),
        border: Border.all(
          color: Colors.black.withOpacity(0.3),
          width: 2,
        ),
      ),
      child: DropdownButton<String>(
        value: value,
        icon: Icon(
          Icons.arrow_drop_down,
          color: theme.primaryTextColor,
          size: isSmallScreen ? 24 : 28,
        ),
        dropdownColor: theme.gradientColors[1],
        underline: Container(),
        isExpanded: true,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          color: theme.primaryTextColor,
        ),
        items: items.map((String item) {
          return DropdownMenuItem<String>(
            value: item,
            child: Center(
              child: Text(
                item,
                style: TextStyle(
                  color: theme.primaryTextColor,
                  fontSize: fontSize,
                ),
              ),
            ),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }
}