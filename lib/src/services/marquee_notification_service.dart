// lib/src/services/marquee_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bingo_app/src/models/marquee_notification_model.dart';

class MarqueeNotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get the current time slot based on current hour
  TimeSlot getCurrentTimeSlot() {
    final now = DateTime.now();
    final hour = now.hour;

    // 1. NIGHT (10 PM to 3 AM)
    // Check if the hour is 10 PM (22) or later, OR 3 AM (3) or earlier.
    if (hour >= 22 || hour < 4) { // Includes 22, 23, 0, 1, 2, 3
      return TimeSlot.night;
    }
    // 2. earlyMorning (4 AM to 9:59 AM) - The new starting point
    else if (hour < 10) { // Includes 4, 5, 6, 7, 8, 9
      return TimeSlot.earlyMorning;
    }
    // 3. beforeLunch (10 AM to 12:59 PM)
    else if (hour < 13) { // Includes 10, 11, 12
      return TimeSlot.beforeLunch;
    }
    // 4. afternoon (1 PM to 6:59 PM) - Based on your original logic (hour < 19)
    else if (hour < 19) { // Includes 13, 14, 15, 16, 17, 18
      return TimeSlot.afternoon;
    }
    // 5. evening (7 PM to 9:59 PM) - The remaining hours
    else { // Includes 19, 20, 21
      return TimeSlot.evening;
    }
  }

  /// Check if current time is a special time (like 11:11)
  bool isSpecialTime() {
    final now = DateTime.now();
    final hour = now.hour;
    final minute = now.minute;

    // Check for 11:11 (both AM and PM)
    return (hour == 11 || hour == 23) && minute == 11;
  }

  /// Get greeting based on time of day (Fixed for Good Night from 10 PM to 3 AM)
  String getTimeBasedGreeting() {
    final now = DateTime.now();
    final hour = now.hour;

    // 1. NIGHT (10 PM to 3 AM)
    // Check if hour is 22 or 23 (10 PM or 11 PM) OR hour is 0, 1, or 2 (12 AM, 1 AM, 2 AM).
    // Note: Since we are checking for 3 AM, 'hour < 3' covers 0, 1, 2.
    if (hour >= 22 || hour < 3) {
      return 'Good Night';
    }
    // 2. MORNING (3 AM to 11 AM)
    else if (hour < 12) { // Covers 3, 4, 5, 6, 7, 8, 9, 10, 11
      return 'Good Morning';
    }
    // 3. AFTERNOON (12 PM to 4 PM)
    else if (hour < 17) { // Covers 12, 13, 14, 15, 16
      return 'Good Afternoon';
    }
    // 4. EVENING (5 PM to 9 PM) - The remaining hours
    else { // Covers 17, 18, 19, 20, 21
      return 'Good Evening';
    }
  }

  /// Get ALL appropriate notifications to display (sorted by priority and creation time)
  Future<List<MarqueeNotification>> getCurrentNotifications() async {
    try {
      final now = DateTime.now();
      final currentTimeSlot = getCurrentTimeSlot();
      final isSpecial = isSpecialTime();

      List<MarqueeNotification> notifications = [];

      // Priority 1: Check for special time notifications (11:11)
      if (isSpecial) {
        final specialQuery = await _firestore
            .collection('marquee_notifications')
            .where('isActive', isEqualTo: true)
            .where('type', isEqualTo: 'timeBasedAuto')
            .where('timeSlot', isEqualTo: 'special')
            .get();

        if (specialQuery.docs.isNotEmpty) {
          notifications.addAll(
              specialQuery.docs.map((doc) => MarqueeNotification.fromFirestore(doc))
          );
        }
      }

      // Priority 2: Check for active custom scheduled messages
      final customQuery = await _firestore
          .collection('marquee_notifications')
          .where('isActive', isEqualTo: true)
          .where('type', isEqualTo: 'custom')
          .get();

      for (var doc in customQuery.docs) {
        final notification = MarqueeNotification.fromFirestore(doc);

        // Check if current time is within the scheduled time range
        if (notification.startTime != null && notification.endTime != null) {
          if (now.isAfter(notification.startTime!) &&
              now.isBefore(notification.endTime!)) {
            notifications.add(notification);
          }
        } else if (notification.startTime == null && notification.endTime == null) {
          // Always active custom message
          notifications.add(notification);
        }
      }

      // Priority 3: Get ALL time-based auto notifications for current slot
      final timeBasedQuery = await _firestore
          .collection('marquee_notifications')
          .where('isActive', isEqualTo: true)
          .where('type', isEqualTo: 'timeBasedAuto')
          .where('timeSlot', isEqualTo: currentTimeSlot.toString().split('.').last)
          .get();

      if (timeBasedQuery.docs.isNotEmpty) {
        notifications.addAll(
            timeBasedQuery.docs.map((doc) => MarqueeNotification.fromFirestore(doc))
        );
      }

      // If no notifications found, add default
      if (notifications.isEmpty) {
        notifications.add(
          MarqueeNotification(
            id: 'default',
            message: '${getTimeBasedGreeting()}! Welcome to Bingo! 🎉',
            type: NotificationType.timeBasedAuto,
            timeSlot: currentTimeSlot,
            isActive: true,
            priority: -1,
            createdAt: DateTime.now(),
          ),
        );
      }

      // Sort notifications:
      // 1. By priority (descending - higher priority first)
      // 2. By creation time (ascending - older first if same priority)
      notifications.sort((a, b) {
        // First compare by priority (descending)
        int priorityComparison = b.priority.compareTo(a.priority);
        if (priorityComparison != 0) {
          return priorityComparison;
        }
        // If priority is same, compare by creation time (ascending)
        return a.createdAt.compareTo(b.createdAt);
      });

      return notifications;
    } catch (e) {
      print('Error getting notifications: $e');
      return [];
    }
  }

  /// Stream of notifications list (updates every minute to check for time changes)
  Stream<List<MarqueeNotification>> notificationStream() async* {
    while (true) {
      yield await getCurrentNotifications();
      await Future.delayed(const Duration(minutes: 1));
    }
  }

  /// Add a new notification (Admin only)
  Future<void> addNotification(MarqueeNotification notification) async {
    await _firestore.collection('marquee_notifications').add(
      notification.toFirestore(),
    );
  }

  /// Update notification
  Future<void> updateNotification(
      String id, Map<String, dynamic> updates) async {
    updates['updatedAt'] = Timestamp.now();
    await _firestore.collection('marquee_notifications').doc(id).update(updates);
  }

  /// Delete notification
  Future<void> deleteNotification(String id) async {
    await _firestore.collection('marquee_notifications').doc(id).delete();
  }

  /// Toggle notification active status
  Future<void> toggleNotificationStatus(String id, bool isActive) async {
    await _firestore.collection('marquee_notifications').doc(id).update({
      'isActive': isActive,
      'updatedAt': Timestamp.now(),
    });
  }

  /// Get all notifications for admin panel
  Stream<List<MarqueeNotification>> getAllNotifications() {
    return _firestore
        .collection('marquee_notifications')
        .orderBy('priority', descending: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => MarqueeNotification.fromFirestore(doc))
        .toList());
  }

  /// Initialize default notifications (run once during setup)
  Future<void> initializeDefaultNotifications() async {
    final defaultNotifications = [
      // Early Morning (Before 10 AM)
      MarqueeNotification(
        id: '',
        message:
        '${getTimeBasedGreeting()}! ☀️ Don\'t forget to have a healthy breakfast. Remember to start your day with gratitude! 🙏',
        type: NotificationType.timeBasedAuto,
        timeSlot: TimeSlot.earlyMorning,
        isActive: true,
        priority: 5,
        iconName: 'wb_sunny',
        colorHex: 'FFFFA726',
        createdAt: DateTime.now(),
      ),
      // Before Lunch (10 AM - 1 PM)
      MarqueeNotification(
        id: '',
        message:
        'Good Morning! 🌤️ Stay hydrated and take short breaks. Lunch time is approaching - fuel your body right! 🍽️',
        type: NotificationType.timeBasedAuto,
        timeSlot: TimeSlot.beforeLunch,
        isActive: true,
        priority: 5,
        iconName: 'coffee',
        colorHex: 'FF66BB6A',
        createdAt: DateTime.now(),
      ),
      // Afternoon (1 PM - 7 PM)
      MarqueeNotification(
        id: '',
        message:
        'Good Afternoon! ⛅ You\'re halfway through the day - keep your spirits up! Take a moment to stretch and breathe. 💪',
        type: NotificationType.timeBasedAuto,
        timeSlot: TimeSlot.afternoon,
        isActive: true,
        priority: 5,
        iconName: 'self_improvement',
        colorHex: 'FF42A5F5',
        createdAt: DateTime.now(),
      ),
      // Evening (7 PM - 10 PM)
      MarqueeNotification(
        id: '',
        message:
        'Good Evening! 🌆 Time to unwind! Don\'t forget dinner and take time to reflect on your day. You\'re doing great! ✨',
        type: NotificationType.timeBasedAuto,
        timeSlot: TimeSlot.evening,
        isActive: true,
        priority: 5,
        iconName: 'wb_twilight',
        colorHex: 'FFFF7043',
        createdAt: DateTime.now(),
      ),
      // Night (After 10 PM)
      MarqueeNotification(
        id: '',
        message:
        'Good Night! 🌙 You did an amazing job today! We\'re proud of you. Sweet dreams and rest well. 💤',
        type: NotificationType.timeBasedAuto,
        timeSlot: TimeSlot.night,
        isActive: true,
        priority: 5,
        iconName: 'bedtime',
        colorHex: 'FF7E57C2',
        createdAt: DateTime.now(),
      ),
      // Special Time (11:11)
      MarqueeNotification(
        id: '',
        message:
        '✨ It\'s ${DateTime.now().hour}:11! Make a wish! The universe is listening. 🌟',
        type: NotificationType.timeBasedAuto,
        timeSlot: TimeSlot.special,
        isActive: true,
        priority: 10,
        iconName: 'auto_awesome',
        colorHex: 'FFFFD700',
        createdAt: DateTime.now(),
      ),
    ];

    // Logic to prevent re-initialization
    for (var notification in defaultNotifications) {
      // 1. Check if a notification for this specific timeSlot already exists
      final existingDocs = await _firestore
          .collection('marquee_notifications')
          .where('type', isEqualTo: notification.type.toString().split('.').last)
          .where('timeSlot', isEqualTo: notification.timeSlot!.toString().split('.').last)
          .limit(1)
          .get();

      // 2. Only add the notification if it is NOT present
      if (existingDocs.docs.isEmpty) {
        await _firestore
            .collection('marquee_notifications')
            .add(notification.toFirestore());
      }
    }
  }
}