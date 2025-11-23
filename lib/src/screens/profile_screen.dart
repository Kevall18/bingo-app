import 'package:bingo_app/src/screens/game_history_screen.dart';
import 'package:bingo_app/src/utils/bingo_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bingo_app/src/controllers/auth_controller.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  int _wins = 0;
  int _losses = 0;
  int _gamesPlayed = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserStats();
  }

  // FIXED: Now reads from the correct location in Firestore
  Future<void> _loadUserStats() async {
    final user = ref.read(authControllerProvider);
    if (user == null) return;

    try {
      // Load from users collection (where multiplayer_controller saves stats)
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (mounted) {
        if (doc.exists) {
          final data = doc.data();
          setState(() {
            _wins = data?['wins'] ?? 0;
            _losses = data?['losses'] ?? 0;
            _gamesPlayed = data?['gamesPlayed'] ?? 0;
            _isLoading = false;
          });
          print('Loaded stats for ${user.uid}: wins=$_wins, losses=$_losses, gamesPlayed=$_gamesPlayed');
        } else {
          // Create the document if it doesn't exist
          await _firestore.collection('users').doc(user.uid).set({
            'email': user.email,
            'displayName': user.displayName,
            'wins': 0,
            'losses': 0,
            'gamesPlayed': 0,
          }, SetOptions(merge: true));
          setState(() {
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      print('Error loading stats: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _changeTheme(WidgetRef ref) {
    final currentTheme = ref.read(themeProvider);
    final currentIndex = bingoThemes.indexOf(currentTheme);
    final nextIndex = (currentIndex + 1) % bingoThemes.length;
    ref.read(themeProvider.notifier).state = bingoThemes[nextIndex];
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider);
    final theme = ref.watch(themeProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Profile',
          style: TextStyle(
              color: theme.primaryTextColor, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.iconColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.palette, color: theme.iconColor),
            onPressed: () => _changeTheme(ref),
            tooltip: 'Change Theme',
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: theme.gradientColors,
          ),
        ),
        child: user == null
            ? Center(
            child: Text('User not logged in.',
                style: TextStyle(color: theme.primaryTextColor)))
            : SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                children: <Widget>[
                  const SizedBox(height: 80),
                  _buildInfoCard(
                      theme, user.displayName ?? 'Anonymous', user.email),
                  const SizedBox(height: 30),
                  _buildStatsCard(theme),
                  const SizedBox(height: 20),
                  _buildHistoryButton(context, theme),
                  const SizedBox(height: 20),
                  _buildLogoutButton(context, ref, theme),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard(BingoTheme theme, String displayName, String? email) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 50,
            backgroundColor: theme.onlineButtonColor,
            child: Text(
              displayName.isNotEmpty ? displayName.substring(0, 1).toUpperCase() : 'A',
              style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: theme.primaryTextColor),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            displayName,
            style: TextStyle(
              color: theme.primaryTextColor,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            email ?? 'No email',
            style: TextStyle(
              color: theme.secondaryTextColor,
              fontSize: 16,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard(BingoTheme theme) {
    final winRate = _gamesPlayed > 0
        ? ((_wins / _gamesPlayed) * 100).toStringAsFixed(1)
        : '0.0';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Text(
            'Game Statistics',
            style: TextStyle(
              color: theme.primaryTextColor,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                  child:
                  _buildStatItem(theme, 'Wins', _wins.toString(), Colors.green)),
              Container(
                width: 1,
                height: 50,
                color: theme.secondaryTextColor.withOpacity(0.5),
              ),
              Expanded(
                  child: _buildStatItem(
                      theme, 'Losses', _losses.toString(), Colors.red)),
            ],
          ),
          const SizedBox(height: 20),
          Divider(color: theme.secondaryTextColor.withOpacity(0.3)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                    theme, 'Played', _gamesPlayed.toString(), theme.onlineButtonColor),
              ),
              Expanded(
                child: _buildStatItem(theme, 'Win Rate', '$winRate%', Colors.amber),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
      BingoTheme theme, String label, String value, Color color) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 32,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: theme.secondaryTextColor,
            fontSize: 16,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryButton(BuildContext context, BingoTheme theme) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton.icon(
        icon: const Icon(Icons.history),
        label: const Text('View Game History', style: TextStyle(fontSize: 18)),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const GameHistoryScreen(),
            ),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.onlineButtonColor.withOpacity(0.8),
          foregroundColor: theme.primaryTextColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoutButton(
      BuildContext context, WidgetRef ref, BingoTheme theme) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton.icon(
        icon: const Icon(Icons.logout),
        label: const Text('Logout', style: TextStyle(fontSize: 18)),
        onPressed: () async {
          await ref.read(authControllerProvider.notifier).signOut();
          if (context.mounted) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.offlineButtonColor.withOpacity(0.8),
          foregroundColor: theme.primaryTextColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }
}