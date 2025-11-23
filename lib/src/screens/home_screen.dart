import 'package:bingo_app/src/models/qoute_model.dart';
import 'package:bingo_app/src/screens/profile_screen.dart';
import 'package:bingo_app/src/services/quotes_service.dart';
import 'package:bingo_app/src/utils/bingo_theme.dart';
import 'package:bingo_app/src/widgets/marquee_notification_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bingo_app/src/controllers/auth_controller.dart';
import 'package:bingo_app/src/models/category_model.dart';
import 'package:bingo_app/src/screens/single_player_screen.dart';
import 'package:bingo_app/src/screens/two_player_lobby_screen.dart';
import 'package:bingo_app/src/screens/admin_dashboard_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final QuoteService _quoteService = QuoteService();
  List<QuoteCategory> _categories = [];
  bool _isLoadingQuote = false;
  bool _isLoadingCategories = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final categories = await _quoteService.getActiveCategories();
    if (mounted) {
      setState(() {
        _categories = categories;
        _isLoadingCategories = false;
      });
    }
  }

  Future<void> _showQuoteByCategory(QuoteCategory category) async {
    final user = ref.read(authControllerProvider);
    if (user == null) {
      _showSnackBar('Please sign in to view quotes');
      return;
    }

    if (_isLoadingQuote) return;
    setState(() => _isLoadingQuote = true);

    try {
      final quote = await _quoteService.getRandomUnviewedQuote(
        user.uid,
        user.viewedQuoteIds,
        category.id,
      );

      if (!mounted) return;

      if (quote == null) {
        final totalQuotes = await _quoteService.getTotalActiveQuotes(category.id);
        if (totalQuotes == 0) {
          _showSnackBar('No ${category.name} quotes available yet. Stay tuned!');
        } else {
          _showSnackBar('You\'ve seen all ${category.name} quotes! Stay tuned for new ones.');
        }
      } else {
        await _quoteService.markQuoteAsViewed(user.uid, quote.id);
        _showQuoteDialog(quote, category);
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Error loading quote. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingQuote = false);
      }
    }
  }

  void _showQuoteDialog(Quote quote, QuoteCategory category) {
    final currentTheme = ref.read(themeProvider);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: currentTheme.gradientColors.last,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: currentTheme.primaryTextColor.withOpacity(0.3), width: 2),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(category.iconData, color: category.color, size: 48),
            const SizedBox(height: 16),
            Text(
              '"${quote.text}"',
              style: TextStyle(
                color: currentTheme.primaryTextColor,
                fontSize: 18,
                fontStyle: FontStyle.italic,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              '- ${quote.author}',
              style: TextStyle(
                color: currentTheme.secondaryTextColor,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: category.color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: currentTheme.primaryTextColor.withOpacity(0.3)),
              ),
              child: Text(
                category.name.toUpperCase(),
                style: TextStyle(
                  color: currentTheme.primaryTextColor,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Close',
              style: TextStyle(color: currentTheme.primaryTextColor),
            ),
          ),
        ],
      ),
    );
  }

  // Show quotes browser with all categories
  void _showQuotesBrowser() {
    final currentTheme = ref.read(themeProvider);
    final user = ref.read(authControllerProvider);
    final screenWidth = MediaQuery.of(context).size.width;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: currentTheme.gradientColors,
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: currentTheme.primaryTextColor.withOpacity(0.3), width: 3),
            ),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: currentTheme.secondaryTextColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'Daily Inspiration',
                        style: TextStyle(
                          color: currentTheme.primaryTextColor,
                          fontSize: screenWidth < 360 ? 18 : (screenWidth < 400 ? 20 : 24),
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Add quote button
                        IconButton(
                          icon: Icon(Icons.add_circle_outline, color: currentTheme.iconColor),
                          onPressed: () => _showAddUserQuoteDialog(),
                          tooltip: 'Add Your Quote',
                        ),
                        IconButton(
                          icon: Icon(Icons.close, color: currentTheme.iconColor),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Divider
              Divider(color: currentTheme.secondaryTextColor, height: 1),
              // Categories grid
              Expanded(
                child: _isLoadingCategories
                    ? Center(child: CircularProgressIndicator(color: currentTheme.primaryTextColor))
                    : GridView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 1.5,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: _categories.length,
                  itemBuilder: (context, index) {
                    final category = _categories[index];
                    return _buildCategoryCard(category, currentTheme);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryCard(QuoteCategory category, BingoTheme theme) {
    return InkWell(
      onTap: () {
        Navigator.pop(context);
        _showQuoteByCategory(category);
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              category.color.withOpacity(0.3),
              category.color.withOpacity(0.1),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.primaryTextColor.withOpacity(0.3), width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(category.iconData, color: category.color, size: 40),
            const SizedBox(height: 8),
            Text(
              category.name,
              style: TextStyle(
                color: theme.primaryTextColor,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // User can add their own quote
  void _showAddUserQuoteDialog() {
    final currentTheme = ref.read(themeProvider);
    final user = ref.read(authControllerProvider);

    if (user == null) {
      _showSnackBar('Please sign in to add quotes');
      return;
    }

    final textController = TextEditingController();
    final authorController = TextEditingController(text: user.displayName ?? user.email);
    String? selectedCategoryId;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: currentTheme.gradientColors.last,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: currentTheme.primaryTextColor.withOpacity(0.3), width: 2),
          ),
          title: Text('Share Your Quote', style: TextStyle(color: currentTheme.primaryTextColor)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedCategoryId,
                  hint: Text('Select Category', style: TextStyle(color: currentTheme.secondaryTextColor)),
                  dropdownColor: currentTheme.gradientColors.last,
                  decoration: InputDecoration(
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: currentTheme.secondaryTextColor),
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: currentTheme.primaryTextColor, width: 2),
                    ),
                  ),
                  items: _categories.map((cat) => DropdownMenuItem(
                    value: cat.id,
                    child: Row(
                      children: [
                        Icon(cat.iconData, color: cat.color, size: 20),
                        const SizedBox(width: 12),
                        Text(cat.name, style: TextStyle(color: currentTheme.primaryTextColor)),
                      ],
                    ),
                  )).toList(),
                  onChanged: (val) => setDialogState(() => selectedCategoryId = val),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: textController,
                  style: TextStyle(color: currentTheme.primaryTextColor),
                  maxLines: 4,
                  maxLength: 300,
                  decoration: InputDecoration(
                    labelText: 'Your Quote',
                    labelStyle: TextStyle(color: currentTheme.secondaryTextColor),
                    hintText: 'Share something inspiring...',
                    hintStyle: TextStyle(color: currentTheme.secondaryTextColor.withOpacity(0.5)),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: currentTheme.secondaryTextColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: currentTheme.primaryTextColor, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: TextStyle(color: currentTheme.secondaryTextColor)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (textController.text.trim().isEmpty || selectedCategoryId == null) {
                  _showSnackBar('Please fill all fields');
                  return;
                }

                Navigator.pop(context);

                try {
                  await _quoteService.addQuote(Quote(
                    id: '',
                    text: textController.text.trim(),
                    author: authorController.text.trim(),
                    categoryId: selectedCategoryId!,
                    isActive: true,
                    createdAt: DateTime.now(),
                  ));

                  _showSnackBar('Quote submitted for review! 🎉');
                } catch (e) {
                  _showSnackBar('Error submitting quote');
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: currentTheme.onlineButtonColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider);
    final currentTheme = ref.watch(themeProvider);
    final Size screenSize = MediaQuery.of(context).size;
    final bool isPortrait = MediaQuery.of(context).orientation == Orientation.portrait;

    double responsiveTextSize(double baseSize) {
      if (screenSize.width < 400) return baseSize * 0.7;
      if (screenSize.width < 600) return baseSize * 0.85;
      return baseSize;
    }

    double buttonHeight() {
      if (screenSize.height < 600) return 60;
      if (screenSize.height < 800) return 70;
      return 80;
    }

    double horizontalButtonPadding() => screenSize.width * 0.8;

    void changeTheme() {
      final currentIndex = bingoThemes.indexOf(currentTheme);
      final nextIndex = (currentIndex + 1) % bingoThemes.length;
      ref.read(themeProvider.notifier).state = bingoThemes[nextIndex];
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: currentTheme.gradientColors,
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        const CyclingMarqueeWidget(),
                        // Top section
                        Padding(
                          padding: EdgeInsets.all(screenSize.width * 0.05),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Kuku apps",
                                style: TextStyle(
                                  color: currentTheme.primaryTextColor,
                                  fontSize: responsiveTextSize(18),
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              Row(
                                children: [
                                  // Quotes button
                                  if (!_isLoadingCategories && _categories.isNotEmpty)
                                    IconButton(
                                      icon: Icon(
                                        Icons.format_quote,
                                        color: currentTheme.iconColor,
                                        size: responsiveTextSize(28),
                                      ),
                                      onPressed: _showQuotesBrowser,
                                      tooltip: 'Daily Quotes',
                                    ),
                                  // Admin button
                                  if (user?.isAdmin == true)
                                    IconButton(
                                      icon: Icon(
                                        Icons.admin_panel_settings,
                                        color: currentTheme.iconColor,
                                        size: responsiveTextSize(28),
                                      ),
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (context) => const AdminDashboardScreen(),
                                          ),
                                        );
                                      },
                                      tooltip: 'Admin Dashboard',
                                    ),
                                  // Theme button
                                  IconButton(
                                    icon: Icon(
                                      Icons.palette,
                                      color: currentTheme.iconColor,
                                      size: responsiveTextSize(28),
                                    ),
                                    onPressed: changeTheme,
                                    tooltip: 'Change Theme',
                                  ),
                                  // Profile button
                                  IconButton(
                                    icon: Icon(
                                      Icons.person,
                                      color: currentTheme.iconColor,
                                      size: responsiveTextSize(28),
                                    ),
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (context) => const ProfileScreen(),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Main BINGO title
                        Expanded(
                          flex: isPortrait ? 2 : 1,
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'BINGO !',
                                  style: TextStyle(
                                    color: currentTheme.primaryTextColor,
                                    fontSize: responsiveTextSize(64),
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 2,
                                  ),
                                ),
                                if (user != null) ...[
                                  SizedBox(height: screenSize.height * 0.02),
                                  Text(
                                    'Welcome, ${user.displayName ?? user.email?.split('@')[0] ?? 'Player'}!',
                                    style: TextStyle(
                                      color: currentTheme.secondaryTextColor,
                                      fontSize: responsiveTextSize(16),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  if (user.isAdmin) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: currentTheme.accentButtonBgColor.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: currentTheme.accentButtonBgColor,
                                          width: 2,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.verified,
                                            color: currentTheme.accentButtonBgColor,
                                            size: 16,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Admin',
                                            style: TextStyle(
                                              color: currentTheme.primaryTextColor,
                                              fontSize: responsiveTextSize(14),
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ],
                            ),
                          ),
                        ),

                        // Game mode buttons
                        Expanded(
                          flex: isPortrait ? 2 : 1,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Offline button
                              Container(
                                width: horizontalButtonPadding(),
                                height: buttonHeight(),
                                margin: EdgeInsets.only(bottom: screenSize.height * 0.025),
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(builder: (context) => const SinglePlayerScreen()),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: currentTheme.offlineButtonColor,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                                    elevation: 5,
                                  ),
                                  child: Text(
                                    'Offline',
                                    style: TextStyle(
                                      fontSize: responsiveTextSize(24),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              // Online button
                              Container(
                                width: horizontalButtonPadding(),
                                height: buttonHeight(),
                                margin: EdgeInsets.only(bottom: screenSize.height * 0.05),
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(builder: (context) => const TwoPlayerLobbyScreen()),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: currentTheme.onlineButtonColor,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                                    elevation: 5,
                                  ),
                                  child: Text(
                                    'Online',
                                    style: TextStyle(
                                      fontSize: responsiveTextSize(24),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Bottom section
                        Expanded(
                          flex: isPortrait ? 1 : 1,
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  // Sound Off button
                                  SizedBox(
                                    width: screenSize.width * 0.35,
                                    height: screenSize.height * 0.08,
                                    child: ElevatedButton(
                                      onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Avaj modhe thi kari levo!')),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: currentTheme.utilityButtonBgColor,
                                        foregroundColor: currentTheme.utilityButtonFgColor,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                      ),
                                      child: Text(
                                        'Sound Off',
                                        style: TextStyle(
                                          fontSize: responsiveTextSize(16),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                  // Purchases button
                                  SizedBox(
                                    width: screenSize.width * 0.35,
                                    height: screenSize.height * 0.08,
                                    child: ElevatedButton(
                                      onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Paisa nai prem aapo :)')),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: currentTheme.utilityButtonBgColor,
                                        foregroundColor: currentTheme.utilityButtonFgColor,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                      ),
                                      child: Text(
                                        'Purchases',
                                        style: TextStyle(
                                          fontSize: responsiveTextSize(16),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Padding(
                                padding: EdgeInsets.only(bottom: screenSize.height * 0.03),
                                child: TextButton(
                                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Tere bin 100 nhi sakte, kisi ke ho nhi sakte!')),
                                  ),
                                  child: Text(
                                    'Privacy Policy',
                                    style: TextStyle(
                                      color: currentTheme.secondaryTextColor,
                                      fontSize: responsiveTextSize(16),
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}