// lib/src/widgets/marquee_notification_widget.dart
//
// Updated with glassmorphism effect and improved counter positioning
//
// INSTALLATION REQUIRED:
// Add to pubspec.yaml:
//   dependencies:
//     marquee: ^2.2.3

import 'package:bingo_app/src/services/marquee_notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bingo_app/src/utils/bingo_theme.dart';
import 'package:bingo_app/src/models/marquee_notification_model.dart';
import 'package:marquee/marquee.dart';
import 'dart:async';
import 'dart:ui';

// ============================================================================
// PROVIDERS
// ============================================================================

final marqueeServiceProvider = Provider<MarqueeNotificationService>((ref) {
  return MarqueeNotificationService();
});

/// Stream provider that provides LIST of current notifications
final currentNotificationsProvider = StreamProvider<List<MarqueeNotification>>((ref) {
  final service = ref.watch(marqueeServiceProvider);
  return service.notificationStream();
});

// ============================================================================
// CYCLING MARQUEE WIDGET - Shows all matching notifications one by one
// ============================================================================

/// A marquee that cycles through all notifications matching the current time slot
///
/// Features:
/// - Shows all notifications for current time slot (not just one)
/// - Automatically cycles through them every 10 seconds
/// - Sorted by priority (high to low), then creation time (oldest first)
/// - Smooth transitions between notifications
/// - Glassmorphism effect for modern look
///
class CyclingMarqueeWidget extends ConsumerStatefulWidget {
  /// Duration to show each notification before cycling to next
  final Duration cycleInterval;

  const CyclingMarqueeWidget({
    super.key,
    this.cycleInterval = const Duration(seconds: 10),
  });

  @override
  ConsumerState<CyclingMarqueeWidget> createState() => _CyclingMarqueeWidgetState();
}

class _CyclingMarqueeWidgetState extends ConsumerState<CyclingMarqueeWidget> {
  int _currentIndex = 0;
  Timer? _cycleTimer;

  @override
  void dispose() {
    _cycleTimer?.cancel();
    super.dispose();
  }

  /// Start cycling through notifications
  void _startCycling(int notificationCount) {
    _cycleTimer?.cancel();

    if (notificationCount <= 1) return; // No need to cycle if only 1 notification

    _cycleTimer = Timer.periodic(widget.cycleInterval, (timer) {
      if (mounted) {
        setState(() {
          _currentIndex = (_currentIndex + 1) % notificationCount;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final notificationsAsync = ref.watch(currentNotificationsProvider);
    final screenWidth = MediaQuery.of(context).size.width;

    return notificationsAsync.when(
      data: (notifications) {
        // If no notifications, hide widget
        if (notifications.isEmpty) {
          _cycleTimer?.cancel();
          return const SizedBox.shrink();
        }

        // Start cycling timer
        _startCycling(notifications.length);

        // Ensure current index is valid
        if (_currentIndex >= notifications.length) {
          _currentIndex = 0;
        }

        final notification = notifications[_currentIndex];
        final iconData = MarqueeNotification.getIconFromName(notification.iconName);

        // Use notification color if available, otherwise use theme color
        final notificationColor = notification.colorHex != null
            ? Color(int.parse('0x${notification.colorHex}'))
            : theme.onlineButtonColor;

        // Calculate responsive sizes
        final height = screenWidth < 360 ? 40.0 : (screenWidth < 400 ? 45.0 : 50.0);
        final fontSize = screenWidth < 360 ? 12.0 : (screenWidth < 400 ? 13.0 : 14.0);

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          transitionBuilder: (Widget child, Animation<double> animation) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.0, 0.3),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: Container(
            key: ValueKey<String>(notification.id),
            height: height,
            width: double.infinity,
            decoration: BoxDecoration(
              // Glassmorphism effect with gradient overlay
              gradient: LinearGradient(
                colors: [
                  notificationColor.withOpacity(0.25),
                  notificationColor.withOpacity(0.12),
                  notificationColor.withOpacity(0.25),
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              border: Border(
                top: BorderSide(
                  color: notificationColor.withOpacity(0.3),
                  width: 1,
                ),
                bottom: BorderSide(
                  color: notificationColor.withOpacity(0.4),
                  width: 1.5,
                ),
              ),
              // Subtle shadow for depth
              boxShadow: [
                BoxShadow(
                  color: notificationColor.withOpacity(0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: Stack(
                  children: [
                    // Marquee text with padding on right for counter
                    Padding(
                      padding: EdgeInsets.only(
                        right: notifications.length > 1 ? 50 : 0,
                      ),
                      child: Marquee(
                        text: '${_getIconText(iconData)}  ${notification.message}  ${_getIconText(iconData)}',
                        style: TextStyle(
                          color: theme.primaryTextColor,
                          fontSize: fontSize,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.5,
                          shadows: [
                            Shadow(
                              color: Colors.black.withOpacity(0.3),
                              offset: const Offset(0, 1),
                              blurRadius: 2,
                            ),
                          ],
                        ),
                        scrollAxis: Axis.horizontal,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        blankSpace: screenWidth * 0.3,
                        velocity: 50.0,
                        pauseAfterRound: Duration.zero,
                        startPadding: 20.0,
                        accelerationDuration: const Duration(seconds: 1),
                        accelerationCurve: Curves.easeInOut,
                        decelerationDuration: const Duration(milliseconds: 500),
                        decelerationCurve: Curves.easeOut,
                      ),
                    ),

                    // Notification counter indicator (if more than 1) - positioned at top right
                    if (notifications.length > 1)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: theme.primaryTextColor.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: theme.primaryTextColor.withOpacity(0.2),
                                  width: 0.5,
                                ),
                              ),
                              child: Text(
                                '${_currentIndex + 1}/${notifications.length}',
                                style: TextStyle(
                                  color: theme.primaryTextColor,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.3,
                                ),
                              ),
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
      },
      loading: () {
        _cycleTimer?.cancel();
        return Container(
          height: 50,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.utilityButtonBgColor.withOpacity(0.3),
                theme.utilityButtonBgColor.withOpacity(0.15),
                theme.utilityButtonBgColor.withOpacity(0.3),
              ],
            ),
          ),
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Center(
                child: SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: theme.primaryTextColor,
                  ),
                ),
              ),
            ),
          ),
        );
      },
      error: (error, stack) {
        _cycleTimer?.cancel();
        return const SizedBox.shrink();
      },
    );
  }

  String _getIconText(IconData iconData) {
    return String.fromCharCode(iconData.codePoint);
  }
}

// ============================================================================
// MANUAL NAVIGATION MARQUEE - User can manually navigate between notifications
// ============================================================================

/// A marquee with manual navigation controls and glassmorphism effect
///
/// Features:
/// - Left/Right arrows to navigate between notifications
/// - Shows current position indicator
/// - Glassmorphism design
///
class NavigableMarqueeWidget extends ConsumerStatefulWidget {
  const NavigableMarqueeWidget({super.key});

  @override
  ConsumerState<NavigableMarqueeWidget> createState() => _NavigableMarqueeWidgetState();
}

class _NavigableMarqueeWidgetState extends ConsumerState<NavigableMarqueeWidget> {
  int _currentIndex = 0;

  void _goToPrevious(int maxIndex) {
    setState(() {
      _currentIndex = _currentIndex > 0 ? _currentIndex - 1 : maxIndex;
    });
  }

  void _goToNext(int maxIndex) {
    setState(() {
      _currentIndex = _currentIndex < maxIndex ? _currentIndex + 1 : 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final notificationsAsync = ref.watch(currentNotificationsProvider);
    final screenWidth = MediaQuery.of(context).size.width;

    return notificationsAsync.when(
      data: (notifications) {
        if (notifications.isEmpty) return const SizedBox.shrink();

        // Ensure current index is valid
        if (_currentIndex >= notifications.length) {
          _currentIndex = 0;
        }

        final notification = notifications[_currentIndex];
        final iconData = MarqueeNotification.getIconFromName(notification.iconName);

        final notificationColor = notification.colorHex != null
            ? Color(int.parse('0x${notification.colorHex}'))
            : theme.onlineButtonColor;

        final height = screenWidth < 360 ? 40.0 : (screenWidth < 400 ? 45.0 : 50.0);
        final fontSize = screenWidth < 360 ? 12.0 : (screenWidth < 400 ? 13.0 : 14.0);

        return Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                notificationColor.withOpacity(0.25),
                notificationColor.withOpacity(0.12),
                notificationColor.withOpacity(0.25),
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            border: Border(
              top: BorderSide(
                color: notificationColor.withOpacity(0.3),
                width: 1,
              ),
              bottom: BorderSide(
                color: notificationColor.withOpacity(0.4),
                width: 1.5,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: notificationColor.withOpacity(0.15),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Stack(
                children: [
                  // Marquee text with padding on right for controls
                  Padding(
                    padding: EdgeInsets.only(
                      right: notifications.length > 1 ? 90 : 0,
                    ),
                    child: Marquee(
                      key: ValueKey<String>(notification.id),
                      text: '${_getIconText(iconData)}  ${notification.message}  ${_getIconText(iconData)}',
                      style: TextStyle(
                        color: theme.primaryTextColor,
                        fontSize: fontSize,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5,
                        shadows: [
                          Shadow(
                            color: Colors.black.withOpacity(0.3),
                            offset: const Offset(0, 1),
                            blurRadius: 2,
                          ),
                        ],
                      ),
                      scrollAxis: Axis.horizontal,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      blankSpace: screenWidth * 0.3,
                      velocity: 50.0,
                      pauseAfterRound: Duration.zero,
                      startPadding: 20.0,
                      accelerationDuration: const Duration(seconds: 1),
                      accelerationCurve: Curves.easeInOut,
                      decelerationDuration: const Duration(milliseconds: 500),
                      decelerationCurve: Curves.easeOut,
                    ),
                  ),

                  // Navigation controls (if more than 1 notification)
                  if (notifications.length > 1)
                    Positioned(
                      right: 6,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                              decoration: BoxDecoration(
                                color: theme.primaryTextColor.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: theme.primaryTextColor.withOpacity(0.2),
                                  width: 0.5,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Previous button
                                  InkWell(
                                    onTap: () => _goToPrevious(notifications.length - 1),
                                    child: Container(
                                      padding: const EdgeInsets.all(3),
                                      child: Icon(
                                        Icons.chevron_left,
                                        color: theme.primaryTextColor,
                                        size: 14,
                                      ),
                                    ),
                                  ),

                                  // Counter
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 2,
                                    ),
                                    child: Text(
                                      '${_currentIndex + 1}/${notifications.length}',
                                      style: TextStyle(
                                        color: theme.primaryTextColor,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ),

                                  // Next button
                                  InkWell(
                                    onTap: () => _goToNext(notifications.length - 1),
                                    child: Container(
                                      padding: const EdgeInsets.all(3),
                                      child: Icon(
                                        Icons.chevron_right,
                                        color: theme.primaryTextColor,
                                        size: 14,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => Container(
        height: 50,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.utilityButtonBgColor.withOpacity(0.3),
              theme.utilityButtonBgColor.withOpacity(0.15),
              theme.utilityButtonBgColor.withOpacity(0.3),
            ],
          ),
        ),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Center(
              child: SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: theme.primaryTextColor,
                ),
              ),
            ),
          ),
        ),
      ),
      error: (error, stack) => const SizedBox.shrink(),
    );
  }

  String _getIconText(IconData iconData) {
    return String.fromCharCode(iconData.codePoint);
  }
}