import 'package:cloud_firestore/cloud_firestore.dart';

class Quote {
  final String id;
  final String text;
  final String author;
  final String categoryId; // Reference to category
  final bool isActive;
  final DateTime createdAt;
  final DateTime? deactivatedAt;

  Quote({
    required this.id,
    required this.text,
    required this.author,
    required this.categoryId,
    this.isActive = true,
    required this.createdAt,
    this.deactivatedAt,
  });

  factory Quote.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Quote(
      id: doc.id,
      text: data['text'] ?? '',
      author: data['author'] ?? 'Anonymous',
      categoryId: data['categoryId'] ?? '',
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      deactivatedAt: (data['deactivatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'text': text,
      'author': author,
      'categoryId': categoryId,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'deactivatedAt': deactivatedAt != null ? Timestamp.fromDate(deactivatedAt!) : null,
    };
  }
}