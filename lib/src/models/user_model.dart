import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String email;
  final String? displayName;
  final int wins;
  final int losses;
  final bool isAdmin;
  final List<String> viewedQuoteIds; // NEW: Track viewed quotes

  AppUser({
    required this.uid,
    required this.email,
    this.displayName,
    this.wins = 0,
    this.losses = 0,
    this.isAdmin = false,
    this.viewedQuoteIds = const [],
  });

  factory AppUser.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> snapshot,
      SnapshotOptions? options,
      ) {
    final data = snapshot.data();
    return AppUser(
      uid: snapshot.id,
      email: data?['email'],
      displayName: data?['displayName'],
      wins: data?['wins'] ?? 0,
      losses: data?['losses'] ?? 0,
      isAdmin: data?['isAdmin'] ?? false,
      viewedQuoteIds: List<String>.from(data?['viewedQuoteIds'] ?? []),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'displayName': displayName,
      'wins': wins,
      'losses': losses,
      'isAdmin': isAdmin,
      'viewedQuoteIds': viewedQuoteIds,
    };
  }

  AppUser copyWith({
    String? uid,
    String? email,
    String? displayName,
    int? wins,
    int? losses,
    bool? isAdmin,
    List<String>? viewedQuoteIds,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      wins: wins ?? this.wins,
      losses: losses ?? this.losses,
      isAdmin: isAdmin ?? this.isAdmin,
      viewedQuoteIds: viewedQuoteIds ?? this.viewedQuoteIds,
    );
  }
}