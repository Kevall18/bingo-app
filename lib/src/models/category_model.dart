import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class QuoteCategory {
  final String id;
  final String name;
  final String iconName; // Store icon name as string
  final String colorHex; // Store color as hex
  final bool isActive;
  final int order; // For sorting
  final DateTime createdAt;

  QuoteCategory({
    required this.id,
    required this.name,
    required this.iconName,
    required this.colorHex,
    this.isActive = true,
    this.order = 0,
    required this.createdAt,
  });

  factory QuoteCategory.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return QuoteCategory(
      id: doc.id,
      name: data['name'] ?? '',
      iconName: data['iconName'] ?? 'favorite',
      colorHex: data['colorHex'] ?? 'FF2196F3',
      isActive: data['isActive'] ?? true,
      order: data['order'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'iconName': iconName,
      'colorHex': colorHex,
      'isActive': isActive,
      'order': order,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

// Helper to get IconData from string
  IconData get iconData => getIconFromName(iconName);

// Helper to get Color from hex
  Color get color => Color(int.parse('0x$colorHex'));

  static IconData getIconFromName(String name) {
    final iconMap = {
      // Original Icons
      'favorite': Icons.favorite,
      'bolt': Icons.bolt,
      'lightbulb': Icons.lightbulb,
      'people': Icons.people,
      'school': Icons.school,
      'sentiment_very_satisfied': Icons.sentiment_very_satisfied,
      'auto_awesome': Icons.auto_awesome,
      'psychology': Icons.psychology,
      'fitness_center': Icons.fitness_center,
      'self_improvement': Icons.self_improvement,
      'spa': Icons.spa,
      'energy_savings_leaf': Icons.energy_savings_leaf,

      // --- Added Icons ---
      'home': Icons.home,
      'settings': Icons.settings,
      'notifications': Icons.notifications,
      'search': Icons.search,
      'add': Icons.add,
      'delete': Icons.delete,
      'edit': Icons.edit,
      'mail': Icons.mail,
      'phone': Icons.phone,
      'person': Icons.person,
      'visibility': Icons.visibility,
      'lock': Icons.lock,
      'camera_alt': Icons.camera_alt,
      'location_on': Icons.location_on,
      'calendar_today': Icons.calendar_today,
      'bookmark': Icons.bookmark,
      'share': Icons.share,
      'shopping_cart': Icons.shopping_cart,
      'dashboard': Icons.dashboard,
    };
    // Returns the icon from the map, or Icons.star as a fallback
    return iconMap[name] ?? Icons.star;
  }
}