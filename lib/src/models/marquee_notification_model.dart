// lib/src/models/marquee_notification_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum NotificationType {
  timeBasedAuto, // Automatically shown based on time
  custom,        // Custom message set by admin
  special        // Special times like 11:11
}

enum TimeSlot {
  earlyMorning,  // Before 10 AM
  beforeLunch,   // 10 AM - 1 PM
  afternoon,     // 1 PM - 7 PM
  evening,       // 7 PM - 10 PM
  night,         // After 10 PM
  special        // Special times like 11:11
}

class MarqueeNotification {
  final String id;
  final String message;
  final NotificationType type;
  final TimeSlot? timeSlot;
  final DateTime? startTime;    // For custom scheduled messages
  final DateTime? endTime;      // For custom scheduled messages
  final bool isActive;
  final int priority;           // Higher priority shows first
  final String? iconName;       // Optional icon
  final String? colorHex;       // Optional custom color
  final DateTime createdAt;
  final DateTime? updatedAt;

  MarqueeNotification({
    required this.id,
    required this.message,
    required this.type,
    this.timeSlot,
    this.startTime,
    this.endTime,
    required this.isActive,
    this.priority = 0,
    this.iconName,
    this.colorHex,
    required this.createdAt,
    this.updatedAt,
  });

  factory MarqueeNotification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MarqueeNotification(
      id: doc.id,
      message: data['message'] ?? '',
      type: NotificationType.values.firstWhere(
            (e) => e.toString() == 'NotificationType.${data['type']}',
        orElse: () => NotificationType.custom,
      ),
      timeSlot: data['timeSlot'] != null
          ? TimeSlot.values.firstWhere(
            (e) => e.toString() == 'TimeSlot.${data['timeSlot']}',
        orElse: () => TimeSlot.afternoon,
      )
          : null,
      startTime: data['startTime'] != null
          ? (data['startTime'] as Timestamp).toDate()
          : null,
      endTime: data['endTime'] != null
          ? (data['endTime'] as Timestamp).toDate()
          : null,
      isActive: data['isActive'] ?? true,
      priority: data['priority'] ?? 0,
      iconName: data['iconName'],
      colorHex: data['colorHex'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'message': message,
      'type': type.toString().split('.').last,
      'timeSlot': timeSlot?.toString().split('.').last,
      'startTime': startTime != null ? Timestamp.fromDate(startTime!) : null,
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'isActive': isActive,
      'priority': priority,
      'iconName': iconName,
      'colorHex': colorHex,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  static IconData getIconFromName(String? name) {
    switch (name) {
      case 'wb_sunny':
        return Icons.wb_sunny;
      case 'nights_stay':
        return Icons.nights_stay;
      case 'restaurant':
        return Icons.restaurant;
      case 'coffee':
        return Icons.coffee;
      case 'bedtime':
        return Icons.bedtime;
      case 'favorite':
        return Icons.favorite;
      case 'celebration':
        return Icons.celebration;
      case 'auto_awesome':
        return Icons.auto_awesome;
      case 'wb_twilight':
        return Icons.wb_twilight;
      case 'self_improvement':
        return Icons.self_improvement;
      default:
        return Icons.notifications_active;
    }
  }

  MarqueeNotification copyWith({
    String? id,
    String? message,
    NotificationType? type,
    TimeSlot? timeSlot,
    DateTime? startTime,
    DateTime? endTime,
    bool? isActive,
    int? priority,
    String? iconName,
    String? colorHex,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MarqueeNotification(
      id: id ?? this.id,
      message: message ?? this.message,
      type: type ?? this.type,
      timeSlot: timeSlot ?? this.timeSlot,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      isActive: isActive ?? this.isActive,
      priority: priority ?? this.priority,
      iconName: iconName ?? this.iconName,
      colorHex: colorHex ?? this.colorHex,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}