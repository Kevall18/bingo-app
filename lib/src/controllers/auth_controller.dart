import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bingo_app/src/models/user_model.dart';
import 'package:bingo_app/src/services/auth_service.dart';
import 'package:flutter_riverpod/legacy.dart';

// Provider for AuthService
final authServiceProvider = Provider<AuthService>((ref) => AuthService());

// Provider for Analytics
final analyticsProvider = Provider<FirebaseAnalytics>((ref) => FirebaseAnalytics.instance);

// StateNotifier for AuthController
class AuthController extends StateNotifier<AppUser?> {
  final AuthService _authService;
  final FirebaseAnalytics _analytics;

  AuthController(this._authService, this._analytics) : super(null) {
    _authService.userStream.listen((User? firebaseUser) async {
      if (firebaseUser != null) {
        state = await _authService.getCurrentAppUser();

        // Set user ID for analytics
        if (state != null) {
          _analytics.setUserId(id: state!.uid);
        }
      } else {
        state = null;
        _analytics.setUserId(id: null);
      }
    });
    _initializeCurrentUser();
  }

  Future<void> _initializeCurrentUser() async {
    try {
      state = await _authService.getCurrentAppUser();

      if (state != null) {
        _analytics.setUserId(id: state!.uid);
      }
    } catch (e) {
      print('Error initializing user: $e');
      state = null;
    }
  }

  Future<String?> register(
      String email, String password, String displayName) async {
    try {
      AppUser? user = await _authService.registerWithEmailAndPassword(
          email, password, displayName);
      if (user != null) {
        state = user;

        // Log signup event
        await _analytics.logSignUp(signUpMethod: 'email');
        await _analytics.setUserId(id: user.uid);

        return null; // No error
      } else {
        return "Registration failed. Please try again.";
      }
    } on FirebaseAuthException catch (e) {
      // Log error event
      _analytics.logEvent(name: 'signup_error', parameters: {'error': e.code});

      switch (e.code) {
        case 'weak-password':
          return 'The password is too weak.';
        case 'email-already-in-use':
          return 'An account already exists for this email.';
        case 'invalid-email':
          return 'The email address is invalid.';
        default:
          return 'Registration failed: ${e.message}';
      }
    } catch (e) {
      print('Registration error: $e');
      return "Registration failed. Please try again.";
    }
  }

  Future<String?> signIn(String email, String password) async {
    try {
      AppUser? user =
      await _authService.signInWithEmailAndPassword(email, password);
      if (user != null) {
        state = user;

        // Log login event
        await _analytics.logLogin(loginMethod: 'email');
        await _analytics.setUserId(id: user.uid);

        return null; // No error
      } else {
        return "Sign in failed. Please check your credentials.";
      }
    } on FirebaseAuthException catch (e) {
      // Log error event
      _analytics.logEvent(name: 'login_error', parameters: {'error': e.code});

      switch (e.code) {
        case 'user-not-found':
          return 'No user found with this email.';
        case 'wrong-password':
          return 'Incorrect password.';
        case 'invalid-email':
          return 'The email address is invalid.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'too-many-requests':
          return 'Too many failed attempts. Please try again later.';
        default:
          return 'Sign in failed: ${e.message}';
      }
    } catch (e) {
      print('Sign in error: $e');
      return "Sign in failed. Please try again.";
    }
  }

  Future<void> signOut() async {
    try {
      // Log logout event
      await _analytics.logEvent(name: 'logout');

      await _authService.signOut();
      state = null;

      // Clear user ID
      await _analytics.setUserId(id: null);
    } catch (e) {
      print('Sign out error: $e');
      state = null;
    }
  }

  Future<String?> updateDisplayName(String newName) async {
    if (state == null) return 'No user logged in';

    final oldUser = state;
    state = state!.copyWith(displayName: newName);

    try {
      await _authService.updateDisplayName(newName);

      // Log profile update
      await _analytics.logEvent(
        name: 'profile_updated',
        parameters: {'field': 'display_name'},
      );

      return null; // Success
    } on FirebaseAuthException catch (e) {
      state = oldUser;
      return 'Failed to update name: ${e.message}';
    } catch (e) {
      state = oldUser;
      print('Update display name error: $e');
      return 'Failed to update name. Please try again.';
    }
  }
}

// Provider for AuthController
final authControllerProvider =
StateNotifierProvider<AuthController, AppUser?>((ref) {
  final authService = ref.watch(authServiceProvider);
  final analytics = ref.watch(analyticsProvider);
  return AuthController(authService, analytics);
});