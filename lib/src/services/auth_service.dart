import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bingo_app/src/models/user_model.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class AuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Register with email and password
  Future<AppUser?> registerWithEmailAndPassword(
      String email, String password, String displayName) async {
    try {
      UserCredential result = await _firebaseAuth.createUserWithEmailAndPassword(
          email: email, password: password);
      User? user = result.user;

      if (user != null) {
        await user.updateDisplayName(displayName);
        AppUser newUser = AppUser(
          uid: user.uid,
          email: email,
          displayName: displayName,
        );
        await _firestore.collection('users').doc(user.uid).set(newUser.toFirestore());

        // Session persistence is automatic in Firebase Auth for web
        // No need for manual persistence
        return newUser;
      }
      return null;
    } catch (e) {
      print(e.toString());
      return null;
    }
  }

  // Sign in with email and password
  Future<AppUser?> signInWithEmailAndPassword(
      String email, String password) async {
    try {
      UserCredential result = await _firebaseAuth.signInWithEmailAndPassword(
          email: email, password: password);
      User? user = result.user;

      if (user != null) {
        // Session persistence is automatic in Firebase Auth for web
        return await _getUserFromFirestore(user.uid);
      }
      return null;
    } catch (e) {
      print(e.toString());
      return null;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } catch (e) {
      print(e.toString());
    }
  }

  // Get current user from Firebase Auth
  Stream<User?> get userStream {
    return _firebaseAuth.authStateChanges();
  }

  // Get AppUser data from Firestore
  Future<AppUser?> _getUserFromFirestore(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return AppUser.fromFirestore(doc as DocumentSnapshot<Map<String, dynamic>>, null);
      }
      return null;
    } catch (e) {
      print(e.toString());
      return null;
    }
  }

  // Get current authenticated AppUser
  Future<AppUser?> getCurrentAppUser() async {
    User? firebaseUser = _firebaseAuth.currentUser;
    if (firebaseUser != null) {
      return await _getUserFromFirestore(firebaseUser.uid);
    }
    return null;
  }

  // Update the user's display name in Firebase Auth and Firestore
  Future<void> updateDisplayName(String newName) async {
    User? user = _firebaseAuth.currentUser;
    if (user != null) {
      try {
        // 1. Update the display name in Firebase Authentication
        await user.updateDisplayName(newName);

        // 2. Update the display name in the Firestore 'users' collection
        await _firestore.collection('users').doc(user.uid).update({
          'displayName': newName,
        });
      } catch (e) {
        print("Error updating display name: ${e.toString()}");
        rethrow;
      }
    }
  }

  // Configure persistence (optional, useful for web)
  Future<void> setPersistence(Persistence persistence) async {
    if (kIsWeb) {
      // On web, you can set different persistence modes:
      // - Persistence.LOCAL: Persists even after browser is closed
      // - Persistence.SESSION: Persists only for the current session
      // - Persistence.NONE: No persistence
      await _firebaseAuth.setPersistence(persistence);
    }
  }
}