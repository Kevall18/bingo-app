import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bingo_app/src/controllers/auth_controller.dart';
import 'package:bingo_app/src/screens/splash_screen.dart';
import 'package:bingo_app/src/screens/home_screen.dart';
import 'package:bingo_app/src/screens/login_screen.dart';
import 'package:bingo_app/src/screens/register_screen.dart';

class AuthWrapper extends ConsumerStatefulWidget {
  const AuthWrapper({super.key});

  @override
  ConsumerState<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends ConsumerState<AuthWrapper> {
  bool _isSplashFinished = false;
  bool _showLogin = true;

  void _onSplashComplete() {
    // This function will be called by the SplashScreen when it's done.
    if (mounted) {
      setState(() {
        _isSplashFinished = true;
      });
    }
  }

  void _toggleAuthScreen() {
    if (mounted) {
      setState(() {
        _showLogin = !_showLogin;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watch for auth state changes
    final user = ref.watch(authControllerProvider);

    // Show splash screen until it reports that it's finished
    if (!_isSplashFinished) {
      return SplashScreen(onInitializationComplete: _onSplashComplete);
    }

    // After splash is done, check authentication status
    if (user != null) {
      // User is logged in, show home screen
      return const HomeScreen();
    }

    // User is not logged in, show login or register screen
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: child,
        );
      },
      child: _showLogin
          ? LoginScreen(
        key: const ValueKey('login'),
        onRegisterTap: _toggleAuthScreen,
      )
          : RegisterScreen(
        key: const ValueKey('register'),
        onLoginTap: _toggleAuthScreen,
      ),
    );
  }
}