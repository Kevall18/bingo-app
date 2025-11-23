import 'package:bingo_app/src/controllers/auth_controller.dart';
import 'package:bingo_app/src/models/category_model.dart';
import 'package:bingo_app/src/models/marquee_notification_model.dart';
import 'package:bingo_app/src/models/qoute_model.dart';
import 'package:bingo_app/src/scripts/setup_categories.dart';
import 'package:bingo_app/src/services/marquee_notification_service.dart';
import 'package:bingo_app/src/utils/bingo_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  int _selectedIndex = 0; // 0: Users, 1: Recent Games, 2: Categories, 3: Quotes, 4: Marquee notification

  void _changeTheme() {
    final currentTheme = ref.read(themeProvider);
    final currentIndex = bingoThemes.indexOf(currentTheme);
    final nextIndex = (currentIndex + 1) % bingoThemes.length;
    ref.read(themeProvider.notifier).state = bingoThemes[nextIndex];
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final user = ref.watch(authControllerProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 800;

    if (user == null || !user.isAdmin) {
      return Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: theme.gradientColors,
            ),
          ),
          child: Center(
            child: Text(
              'Please sign in as admin',
              style: TextStyle(color: theme.primaryTextColor, fontSize: 18),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: theme.gradientColors,
          ),
        ),
        child: SafeArea(
          child: isDesktop ? _buildDesktopLayout(theme, user) : _buildMobileLayout(theme, user),
        ),
      ),
    );
  }

  Widget _buildDesktopLayout(BingoTheme theme, user) {
    return Row(
      children: [
        Container(
          width: 250,
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.2),
            border: Border(right: BorderSide(color: theme.secondaryTextColor.withOpacity(0.3))),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Row(
                  children: [
                    Icon(Icons.admin_panel_settings, color: theme.iconColor, size: 32),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Admin Panel',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryTextColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _buildNavItem(theme, Icons.people, 'Users', 0),
              _buildNavItem(theme, Icons.history, 'Recent Games', 1),
              _buildNavItem(theme, Icons.category, 'Categories', 2),
              _buildNavItem(theme, Icons.format_quote, 'Quotes', 3),
              _buildNavItem(theme, Icons.format_quote, 'Marquee notification', 4),

              const Spacer(),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.data_saver_on_outlined, color: theme.iconColor),
                      title: Text('Populate data', style: TextStyle(color: theme.primaryTextColor)),
                      onTap: _populateQuotesData,
                    ),
                    ListTile(
                      leading: Icon(Icons.announcement, color: theme.iconColor),
                      title: Text('Init Marquee', style: TextStyle(color: theme.primaryTextColor)),
                      onTap: _initializeMarqueeNotifications,
                    ),
                    ListTile(
                      leading: Icon(Icons.palette, color: theme.iconColor),
                      title: Text('Theme', style: TextStyle(color: theme.primaryTextColor)),
                      onTap: _changeTheme,
                    ),
                    ListTile(
                      leading: const Icon(Icons.logout, color: Colors.red),
                      title: Text('Logout', style: TextStyle(color: theme.primaryTextColor)),
                      onTap: () async {
                        await ref.read(authControllerProvider.notifier).signOut();
                        if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(child: _buildCurrentView(theme)),
      ],
    );
  }

  Widget _buildMobileLayout(BingoTheme theme, user) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back, color: theme.iconColor, size: 28),
                onPressed: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: Text(
                  'Admin Dashboard',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: theme.primaryTextColor,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              PopupMenuButton(
                icon: Icon(Icons.more_vert, color: theme.iconColor),
                color: theme.gradientColors.last,
                itemBuilder: (context) => [
                  PopupMenuItem(
                    child: ListTile(
                      leading: Icon(Icons.palette, color: theme.iconColor),
                      title: Text('Change Theme', style: TextStyle(color: theme.primaryTextColor)),
                    ),
                    onTap: _changeTheme,
                  ),
                  PopupMenuItem(
                    child: ListTile(
                      leading: Icon(Icons.data_saver_on_outlined, color: theme.iconColor),
                      title: Text('Populate data', style: TextStyle(color: theme.primaryTextColor)),
                    ),
                    onTap: _populateQuotesData,
                  ),
                  PopupMenuItem(
                    child: ListTile(
                      leading: Icon(Icons.announcement, color: theme.iconColor),
                      title: Text('Init Marquee', style: TextStyle(color: theme.primaryTextColor)),
                    ),
                    onTap: _initializeMarqueeNotifications,
                  ),
                  PopupMenuItem(
                    child: ListTile(
                      leading: const Icon(Icons.logout, color: Colors.red),
                      title: Text('Logout', style: TextStyle(color: theme.primaryTextColor)),
                    ),
                    onTap: () async {
                      await ref.read(authControllerProvider.notifier).signOut();
                      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          height: 50,
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.25),
            borderRadius: BorderRadius.circular(25),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildTabButton(theme, 'Users', 0),
                _buildTabButton(theme, 'Games', 1),
                _buildTabButton(theme, 'Categories', 2),
                _buildTabButton(theme, 'Quotes', 3),
                _buildTabButton(theme, 'Marquee', 4),

              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(child: _buildCurrentView(theme)),
      ],
    );
  }
  Future<void> _populateQuotesData() async {
    // Show confirmation dialog first
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Populate Initial Data?'),
        content: const Text(
          'This will add initial categories and quotes to your database. '
              'Existing data will not be duplicated.\n\n'
              'Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Populate'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      await QuotePopulationScript().populateInitialData();

      if (mounted) {
        Navigator.pop(context); // Close loading
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Data populated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  Widget _buildCurrentView(BingoTheme theme) {
    switch (_selectedIndex) {
      case 0:
        return _buildUsersView(theme);
      case 1:
        return _buildRecentGamesView(theme);
      case 2:
        return _buildCategoriesView(theme);
      case 3:
        return _buildQuotesView(theme);
      case 4:
        return _buildMarqueeView(theme);
      default:
        return _buildUsersView(theme);
    }
  }

  Widget _buildNavItem(BingoTheme theme, IconData icon, String label, int index) {
    final isSelected = _selectedIndex == index;
    return InkWell(
      onTap: () => setState(() => _selectedIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? theme.onlineButtonColor.withOpacity(0.3) : Colors.transparent,
          border: Border(
            left: BorderSide(
              color: isSelected ? theme.onlineButtonColor : Colors.transparent,
              width: 4,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? theme.onlineButtonColor : theme.secondaryTextColor),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? theme.primaryTextColor : theme.secondaryTextColor,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton(BingoTheme theme, String label, int index) {
    final isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      child: Container(
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: isSelected ? theme.onlineButtonColor : Colors.transparent,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: theme.primaryTextColor,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  // CATEGORIES VIEW
  Widget _buildCategoriesView(BingoTheme theme) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              final showFullButton = availableWidth > 400;

              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      'Quote Categories',
                      style: TextStyle(
                        color: theme.primaryTextColor,
                        fontSize: availableWidth < 360 ? 18 : (availableWidth < 400 ? 20 : 24),
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  showFullButton
                      ? ElevatedButton.icon(
                    onPressed: () => _showAddCategoryDialog(theme),
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text('Add Category'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.onlineButtonColor,
                      foregroundColor: theme.primaryTextColor,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  )
                      : IconButton(
                    onPressed: () => _showAddCategoryDialog(theme),
                    icon: const Icon(Icons.add_circle),
                    color: theme.onlineButtonColor,
                    tooltip: 'Add Category',
                  ),
                ],
              );
            },
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('quote_categories').orderBy('order').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      'Error: ${snapshot.error}',
                      style: TextStyle(color: theme.primaryTextColor),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator(color: theme.primaryTextColor));
              }

              final categories = snapshot.data?.docs ?? [];

              if (categories.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      'No categories yet',
                      style: TextStyle(color: theme.primaryTextColor, fontSize: 18),
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: categories.length,
                itemBuilder: (context, index) {
                  final category = QuoteCategory.fromFirestore(categories[index]);
                  return _buildCategoryCard(theme, category);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryCard(BingoTheme theme, QuoteCategory category) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: Colors.white.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: category.color.withOpacity(0.3),
          child: Icon(category.iconData, color: category.color),
        ),
        title: Text(
          category.name,
          style: TextStyle(color: theme.primaryTextColor, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Order: ${category.order} | ${category.isActive ? "Active" : "Inactive"}',
          style: TextStyle(color: theme.secondaryTextColor),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(
              value: category.isActive,
              onChanged: (val) => _toggleCategoryStatus(category.id, val),
              activeColor: theme.onlineButtonColor,
            ),
            PopupMenuButton(
              icon: Icon(Icons.more_vert, color: theme.iconColor),
              color: theme.gradientColors.last,
              itemBuilder: (context) => [
                PopupMenuItem(
                  child: Text('Edit', style: TextStyle(color: theme.primaryTextColor)),
                  onTap: () => Future.delayed(Duration.zero, () => _showEditCategoryDialog(theme, category)),
                ),
                PopupMenuItem(
                  child: Text('Delete', style: TextStyle(color: Colors.red)),
                  onTap: () => _deleteCategory(category.id),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // QUOTES VIEW
  Widget _buildQuotesView(BingoTheme theme) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Quotes',
                style: TextStyle(
                  color: theme.primaryTextColor,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showAddQuoteDialog(theme),
                icon: const Icon(Icons.add),
                label: const Text('Add Quote'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.onlineButtonColor,
                  foregroundColor: theme.primaryTextColor,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('quotes').orderBy('createdAt', descending: true).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}', style: TextStyle(color: theme.primaryTextColor)));
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator(color: theme.primaryTextColor));
              }

              final quotes = snapshot.data?.docs ?? [];

              if (quotes.isEmpty) {
                return Center(
                  child: Text('No quotes yet', style: TextStyle(color: theme.primaryTextColor, fontSize: 18)),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: quotes.length,
                itemBuilder: (context, index) {
                  final quote = Quote.fromFirestore(quotes[index]);
                  return _buildQuoteCard(theme, quote);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildQuoteCard(BingoTheme theme, Quote quote) {
    return FutureBuilder<DocumentSnapshot>(
      future: _firestore.collection('quote_categories').doc(quote.categoryId).get(),
      builder: (context, snapshot) {
        String categoryName = 'Unknown';
        if (snapshot.hasData && snapshot.data!.exists) {
          categoryName = (snapshot.data!.data() as Map<String, dynamic>)['name'] ?? 'Unknown';
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          color: Colors.white.withOpacity(0.1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: quote.isActive ? Colors.green.withOpacity(0.3) : Colors.grey.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        quote.isActive ? 'Active' : 'Inactive',
                        style: TextStyle(color: theme.primaryTextColor, fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        categoryName,
                        style: TextStyle(color: theme.primaryTextColor, fontSize: 12),
                      ),
                    ),
                    const Spacer(),
                    PopupMenuButton(
                      icon: Icon(Icons.more_vert, color: theme.iconColor),
                      color: theme.gradientColors.last,
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          child: Text('Edit', style: TextStyle(color: theme.primaryTextColor)),
                          onTap: () => Future.delayed(Duration.zero, () => _showEditQuoteDialog(theme, quote)),
                        ),
                        PopupMenuItem(
                          child: Text(
                            quote.isActive ? 'Deactivate' : 'Activate',
                            style: TextStyle(color: theme.primaryTextColor),
                          ),
                          onTap: () => _toggleQuoteStatus(quote.id, !quote.isActive),
                        ),
                        PopupMenuItem(
                          child: Text('Delete', style: TextStyle(color: Colors.red)),
                          onTap: () => _deleteQuote(quote.id),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '"${quote.text}"',
                  style: TextStyle(
                    color: theme.primaryTextColor,
                    fontSize: 16,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '- ${quote.author}',
                  style: TextStyle(color: theme.secondaryTextColor, fontSize: 14),
                ),
                const SizedBox(height: 8),
                Text(
                  DateFormat('MMM dd, yyyy').format(quote.createdAt),
                  style: TextStyle(color: theme.secondaryTextColor, fontSize: 12),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Category Dialogs
  void _showAddCategoryDialog(BingoTheme theme) {
    final nameController = TextEditingController();
    final orderController = TextEditingController(text: '0');
    String selectedIcon = 'favorite';
    String selectedColor = 'FF2196F3';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          backgroundColor: theme.gradientColors.last,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.9,
              maxHeight: MediaQuery.of(context).size.height * 0.8,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Add Category',
                    style: TextStyle(
                      color: theme.primaryTextColor,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Category Name Field
                          TextField(
                            controller: nameController,
                            style: TextStyle(color: theme.primaryTextColor),
                            decoration: InputDecoration(
                              labelText: 'Category Name',
                              labelStyle: TextStyle(color: theme.secondaryTextColor),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: theme.secondaryTextColor),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: theme.secondaryTextColor),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: theme.onlineButtonColor),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Display Order Field
                          TextField(
                            controller: orderController,
                            keyboardType: TextInputType.number,
                            style: TextStyle(color: theme.primaryTextColor),
                            decoration: InputDecoration(
                              labelText: 'Display Order',
                              labelStyle: TextStyle(color: theme.secondaryTextColor),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: theme.secondaryTextColor),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: theme.secondaryTextColor),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: theme.onlineButtonColor),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Icon Selection - Responsive Dropdown
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              border: Border.all(color: theme.secondaryTextColor),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: DropdownButton<String>(
                              value: selectedIcon,
                              dropdownColor: theme.gradientColors.last,
                              isExpanded: true,
                              underline: const SizedBox(), // Remove default underline
                              icon: Icon(Icons.arrow_drop_down, color: theme.iconColor),
                              style: TextStyle(color: theme.primaryTextColor, fontSize: 16),
                              items: [
                                'favorite', 'bolt', 'lightbulb', 'people', 'school',
                                'sentiment_very_satisfied', 'auto_awesome', 'psychology',
                                'fitness_center', 'self_improvement', 'spa', 'energy_savings_leaf'
                              ].map((icon) {
                                return DropdownMenuItem(
                                  value: icon,
                                  child: LayoutBuilder(
                                    builder: (context, constraints) {
                                      final isSmallScreen = constraints.maxWidth < 200;
                                      return Row(
                                        children: [
                                          Icon(
                                            QuoteCategory.getIconFromName(icon),
                                            color: theme.iconColor,
                                            size: isSmallScreen ? 18 : 24,
                                          ),
                                          const SizedBox(width: 12),
                                          if (!isSmallScreen)
                                            Expanded(
                                              child: Text(
                                                icon,
                                                style: TextStyle(
                                                  color: theme.primaryTextColor,
                                                  fontSize: 14,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                        ],
                                      );
                                    },
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) => setDialogState(() => selectedIcon = val!),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Color Selection - Responsive Grid
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Select Color:',
                                style: TextStyle(
                                  color: theme.primaryTextColor,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final availableWidth = constraints.maxWidth;
                                  final itemSize = availableWidth < 300 ? 35.0 : 40.0;
                                  final spacing = availableWidth < 300 ? 6.0 : 8.0;

                                  return Wrap(
                                    spacing: spacing,
                                    runSpacing: spacing,
                                    alignment: WrapAlignment.center,
                                    children: [
                                      'FF2196F3', 'FFF44336', 'FF4CAF50', 'FFFF9800',
                                      'FF9C27B0', 'FF00BCD4', 'FFFF5722', 'FF795548'
                                    ].map((color) {
                                      final isSelected = color == selectedColor;
                                      return GestureDetector(
                                        onTap: () => setDialogState(() => selectedColor = color),
                                        child: Container(
                                          width: itemSize,
                                          height: itemSize,
                                          decoration: BoxDecoration(
                                            color: Color(int.parse('0x$color')),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: isSelected ? Colors.white : Colors.transparent,
                                              width: isSelected ? 3 : 1,
                                            ),
                                            boxShadow: [
                                              if (isSelected)
                                                BoxShadow(
                                                  color: Colors.black.withOpacity(0.3),
                                                  blurRadius: 4,
                                                  offset: const Offset(0, 2),
                                                ),
                                            ],
                                          ),
                                          child: isSelected
                                              ? Icon(
                                            Icons.check,
                                            color: Colors.white,
                                            size: itemSize * 0.5,
                                          )
                                              : null,
                                        ),
                                      );
                                    }).toList(),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Buttons - Responsive layout
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isNarrow = constraints.maxWidth < 300;

                      return isNarrow
                          ? Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () async {
                                if (nameController.text.trim().isEmpty) {
                                  _showSnackBar('Please enter a category name');
                                  return;
                                }

                                await _firestore.collection('quote_categories').add({
                                  'name': nameController.text.trim(),
                                  'iconName': selectedIcon,
                                  'colorHex': selectedColor,
                                  'isActive': true,
                                  'order': int.tryParse(orderController.text) ?? 0,
                                  'createdAt': Timestamp.now(),
                                });

                                if (context.mounted) Navigator.pop(context);
                                _showSnackBar('Category added successfully');
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.onlineButtonColor,
                                foregroundColor: theme.primaryTextColor,
                              ),
                              child: const Text('Add Category'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(
                                'Cancel',
                                style: TextStyle(color: theme.secondaryTextColor),
                              ),
                            ),
                          ),
                        ],
                      )
                          : Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(
                                'Cancel',
                                style: TextStyle(color: theme.secondaryTextColor),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                if (nameController.text.trim().isEmpty) {
                                  _showSnackBar('Please enter a category name');
                                  return;
                                }

                                await _firestore.collection('quote_categories').add({
                                  'name': nameController.text.trim(),
                                  'iconName': selectedIcon,
                                  'colorHex': selectedColor,
                                  'isActive': true,
                                  'order': int.tryParse(orderController.text) ?? 0,
                                  'createdAt': Timestamp.now(),
                                });

                                if (context.mounted) Navigator.pop(context);
                                _showSnackBar('Category added successfully');
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.onlineButtonColor,
                                foregroundColor: theme.primaryTextColor,
                              ),
                              child: const Text('Add'),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
  void _showEditCategoryDialog(BingoTheme theme, QuoteCategory category) {
    final nameController = TextEditingController(text: category.name);
    final orderController = TextEditingController(text: category.order.toString());
    String selectedIcon = category.iconName;
    String selectedColor = category.colorHex;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          backgroundColor: theme.gradientColors.last,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.9,
              maxHeight: MediaQuery.of(context).size.height * 0.8,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Edit Category',
                    style: TextStyle(
                      color: theme.primaryTextColor,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Category Name Field
                          TextField(
                            controller: nameController,
                            style: TextStyle(color: theme.primaryTextColor),
                            decoration: InputDecoration(
                              labelText: 'Category Name',
                              labelStyle: TextStyle(color: theme.secondaryTextColor),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: theme.secondaryTextColor),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: theme.secondaryTextColor),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: theme.onlineButtonColor),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Display Order Field
                          TextField(
                            controller: orderController,
                            keyboardType: TextInputType.number,
                            style: TextStyle(color: theme.primaryTextColor),
                            decoration: InputDecoration(
                              labelText: 'Display Order',
                              labelStyle: TextStyle(color: theme.secondaryTextColor),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: theme.secondaryTextColor),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: theme.secondaryTextColor),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(color: theme.onlineButtonColor),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Icon Selection - Responsive Dropdown
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Select Icon:',
                                style: TextStyle(
                                  color: theme.primaryTextColor,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  border: Border.all(color: theme.secondaryTextColor),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: DropdownButton<String>(
                                  value: selectedIcon,
                                  dropdownColor: theme.gradientColors.last,
                                  isExpanded: true,
                                  underline: const SizedBox(), // Remove default underline
                                  icon: Icon(Icons.arrow_drop_down, color: theme.iconColor),
                                  style: TextStyle(color: theme.primaryTextColor, fontSize: 16),
                                  items: [
                                    'favorite', 'bolt', 'lightbulb', 'people', 'school',
                                    'sentiment_very_satisfied', 'auto_awesome', 'psychology',
                                    'fitness_center', 'self_improvement', 'spa', 'energy_savings_leaf'
                                  ].map((icon) {
                                    return DropdownMenuItem(
                                      value: icon,
                                      child: LayoutBuilder(
                                        builder: (context, constraints) {
                                          final isSmallScreen = constraints.maxWidth < 200;
                                          return Row(
                                            children: [
                                              Icon(
                                                QuoteCategory.getIconFromName(icon),
                                                color: theme.iconColor,
                                                size: isSmallScreen ? 18 : 24,
                                              ),
                                              const SizedBox(width: 12),
                                              if (!isSmallScreen)
                                                Expanded(
                                                  child: Text(
                                                    icon,
                                                    style: TextStyle(
                                                      color: theme.primaryTextColor,
                                                      fontSize: 14,
                                                    ),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                            ],
                                          );
                                        },
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (val) => setDialogState(() => selectedIcon = val!),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Color Selection - Responsive Grid
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Select Color:',
                                style: TextStyle(
                                  color: theme.primaryTextColor,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final availableWidth = constraints.maxWidth;
                                  final itemSize = availableWidth < 300 ? 35.0 : 40.0;
                                  final spacing = availableWidth < 300 ? 6.0 : 8.0;

                                  return Wrap(
                                    spacing: spacing,
                                    runSpacing: spacing,
                                    alignment: WrapAlignment.center,
                                    children: [
                                      'FF2196F3', 'FFF44336', 'FF4CAF50', 'FFFF9800',
                                      'FF9C27B0', 'FF00BCD4', 'FFFF5722', 'FF795548'
                                    ].map((color) {
                                      final isSelected = color == selectedColor;
                                      return GestureDetector(
                                        onTap: () => setDialogState(() => selectedColor = color),
                                        child: Container(
                                          width: itemSize,
                                          height: itemSize,
                                          decoration: BoxDecoration(
                                            color: Color(int.parse('0x$color')),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: isSelected ? Colors.white : Colors.transparent,
                                              width: isSelected ? 3 : 1,
                                            ),
                                            boxShadow: [
                                              if (isSelected)
                                                BoxShadow(
                                                  color: Colors.black.withOpacity(0.3),
                                                  blurRadius: 4,
                                                  offset: const Offset(0, 2),
                                                ),
                                            ],
                                          ),
                                          child: isSelected
                                              ? Icon(
                                            Icons.check,
                                            color: Colors.white,
                                            size: itemSize * 0.5,
                                          )
                                              : null,
                                        ),
                                      );
                                    }).toList(),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Buttons - Responsive layout
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isNarrow = constraints.maxWidth < 300;

                      return isNarrow
                          ? Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () async {
                                if (nameController.text.trim().isEmpty) {
                                  _showSnackBar('Please enter a category name');
                                  return;
                                }

                                await _firestore.collection('quote_categories').doc(category.id).update({
                                  'name': nameController.text.trim(),
                                  'iconName': selectedIcon,
                                  'colorHex': selectedColor,
                                  'order': int.tryParse(orderController.text) ?? category.order,
                                });

                                if (context.mounted) Navigator.pop(context);
                                _showSnackBar('Category updated successfully');
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.onlineButtonColor,
                                foregroundColor: theme.primaryTextColor,
                              ),
                              child: const Text('Update Category'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(
                                'Cancel',
                                style: TextStyle(color: theme.secondaryTextColor),
                              ),
                            ),
                          ),
                        ],
                      )
                          : Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(
                                'Cancel',
                                style: TextStyle(color: theme.secondaryTextColor),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                if (nameController.text.trim().isEmpty) {
                                  _showSnackBar('Please enter a category name');
                                  return;
                                }

                                await _firestore.collection('quote_categories').doc(category.id).update({
                                  'name': nameController.text.trim(),
                                  'iconName': selectedIcon,
                                  'colorHex': selectedColor,
                                  'order': int.tryParse(orderController.text) ?? category.order,
                                });

                                if (context.mounted) Navigator.pop(context);
                                _showSnackBar('Category updated successfully');
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.onlineButtonColor,
                                foregroundColor: theme.primaryTextColor,
                              ),
                              child: const Text('Update'),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
  // Quote Dialogs
  void _showAddQuoteDialog(BingoTheme theme) {
    final textController = TextEditingController();
    final authorController = TextEditingController();
    String? selectedCategoryId;

    showDialog(
        context: context,
        builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
        backgroundColor: theme.gradientColors.last,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    title: Text('Add Quote', style: TextStyle(color: theme.primaryTextColor)),
    content: SingleChildScrollView(
    child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
    StreamBuilder<QuerySnapshot>(
    stream: _firestore.collection('quote_categories').where('isActive', isEqualTo: true).snapshots(),
    builder: (context, snapshot) {
    if (!snapshot.hasData) return const CircularProgressIndicator();

    final categories = snapshot.data!.docs.map((doc) => QuoteCategory.fromFirestore(doc)).toList();

    return DropdownButton<String>(
    value: selectedCategoryId,
    hint: Text('Select Category', style: TextStyle(color: theme.secondaryTextColor)),
    dropdownColor: theme.gradientColors.last,
    isExpanded: true,
    items: categories.map((cat) => DropdownMenuItem(
    value: cat.id,
    child: Row(
    children: [
    Icon(cat.iconData, color: cat.color),
    const SizedBox(width: 12),
    Text(cat.name, style: TextStyle(color: theme.primaryTextColor)),
    ],
    ),
    )).toList(),
    onChanged: (val) => setDialogState(() => selectedCategoryId = val),
    );
    },
    ),
      // Continue from where the admin_dashboard_screen.dart was cut off

      const SizedBox(height: 16),
      TextField(
        controller: textController,
        style: TextStyle(color: theme.primaryTextColor),
        maxLines: 3,
        decoration: InputDecoration(
          labelText: 'Quote Text',
          labelStyle: TextStyle(color: theme.secondaryTextColor),
          enabledBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: theme.secondaryTextColor),
          ),
        ),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: authorController,
        style: TextStyle(color: theme.primaryTextColor),
        decoration: InputDecoration(
          labelText: 'Author',
          labelStyle: TextStyle(color: theme.secondaryTextColor),
          enabledBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: theme.secondaryTextColor),
          ),
        ),
      ),
    ],
    ),
    ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: TextStyle(color: theme.secondaryTextColor)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (textController.text.trim().isEmpty || selectedCategoryId == null) {
                  _showSnackBar('Please fill all fields');
                  return;
                }

                // Check for duplicates
                final existingQuote = await _firestore
                    .collection('quotes')
                    .where('text', isEqualTo: textController.text.trim())
                    .limit(1)
                    .get();

                if (existingQuote.docs.isNotEmpty) {
                  _showSnackBar('This quote already exists!');
                  return;
                }

                await _firestore.collection('quotes').add({
                  'text': textController.text.trim(),
                  'author': authorController.text.trim().isEmpty
                      ? 'Anonymous'
                      : authorController.text.trim(),
                  'categoryId': selectedCategoryId,
                  'isActive': true,
                  'createdAt': Timestamp.now(),
                });

                if (context.mounted) Navigator.pop(context);
                _showSnackBar('Quote added successfully');
              },
              style: ElevatedButton.styleFrom(backgroundColor: theme.onlineButtonColor),
              child: Text('Add', style: TextStyle(color: theme.primaryTextColor)),
            ),
          ],
        ),
        ));
  }

  void _showEditQuoteDialog(BingoTheme theme, Quote quote) {
    final textController = TextEditingController(text: quote.text);
    final authorController = TextEditingController(text: quote.author);
    String? selectedCategoryId = quote.categoryId;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: theme.gradientColors.last,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Edit Quote', style: TextStyle(color: theme.primaryTextColor)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StreamBuilder<QuerySnapshot>(
                  stream: _firestore.collection('quote_categories').where('isActive', isEqualTo: true).snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const CircularProgressIndicator();
                    final categories = snapshot.data!.docs.map((doc) => QuoteCategory.fromFirestore(doc)).toList();
                    return DropdownButton<String>(
                      value: selectedCategoryId,
                      dropdownColor: theme.gradientColors.last,
                      isExpanded: true,
                      items: categories.map((cat) => DropdownMenuItem(
                        value: cat.id,
                        child: Row(
                          children: [
                            Icon(cat.iconData, color: cat.color),
                            const SizedBox(width: 12),
                            Text(cat.name, style: TextStyle(color: theme.primaryTextColor)),
                          ],
                        ),
                      )).toList(),
                      onChanged: (val) => setDialogState(() => selectedCategoryId = val),
                    );
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: textController,
                  style: TextStyle(color: theme.primaryTextColor),
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Quote Text',
                    labelStyle: TextStyle(color: theme.secondaryTextColor),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: theme.secondaryTextColor)),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: authorController,
                  style: TextStyle(color: theme.primaryTextColor),
                  decoration: InputDecoration(
                    labelText: 'Author',
                    labelStyle: TextStyle(color: theme.secondaryTextColor),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: theme.secondaryTextColor)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: TextStyle(color: theme.secondaryTextColor)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (textController.text.trim().isEmpty || selectedCategoryId == null) return;
                await _firestore.collection('quotes').doc(quote.id).update({
                  'text': textController.text.trim(),
                  'author': authorController.text.trim(),
                  'categoryId': selectedCategoryId,
                });
                if (context.mounted) Navigator.pop(context);
                _showSnackBar('Quote updated successfully');
              },
              style: ElevatedButton.styleFrom(backgroundColor: theme.onlineButtonColor),
              child: Text('Update', style: TextStyle(color: theme.primaryTextColor)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleCategoryStatus(String categoryId, bool isActive) async {
    await _firestore.collection('quote_categories').doc(categoryId).update({'isActive': isActive});
  }

  Future<void> _deleteCategory(String categoryId) async {
    // Check if category has quotes
    final quotesCount = await _firestore
        .collection('quotes')
        .where('categoryId', isEqualTo: categoryId)
        .count()
        .get();

    if ((quotesCount.count ?? 0) > 0) {
      _showSnackBar('Cannot delete category with quotes. Delete quotes first.');
      return;
    }

    await _firestore.collection('quote_categories').doc(categoryId).delete();
    _showSnackBar('Category deleted');
  }

  Future<void> _toggleQuoteStatus(String quoteId, bool isActive) async {
    await _firestore.collection('quotes').doc(quoteId).update({'isActive': isActive});
  }

  Future<void> _deleteQuote(String quoteId) async {
    await _firestore.collection('quotes').doc(quoteId).delete();
    _showSnackBar('Quote deleted');
  }

  Widget _buildMarqueeView(BingoTheme theme) {
    final marqueeService = MarqueeNotificationService();

    return Column(
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              final showFullButton = availableWidth > 400;

              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Marquee Notifications',
                          style: TextStyle(
                            color: theme.primaryTextColor,
                            fontSize: availableWidth < 360 ? 18 : (availableWidth < 400 ? 20 : 24),
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Manage time-based & custom messages',
                          style: TextStyle(
                            color: theme.secondaryTextColor,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  showFullButton
                      ? ElevatedButton.icon(
                    onPressed: () => _showAddMarqueeDialog(theme, marqueeService),
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text('Add Message'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.onlineButtonColor,
                      foregroundColor: theme.primaryTextColor,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  )
                      : IconButton(
                    onPressed: () => _showAddMarqueeDialog(theme, marqueeService),
                    icon: const Icon(Icons.add_circle),
                    color: theme.onlineButtonColor,
                    tooltip: 'Add Message',
                  ),
                ],
              );
            },
          ),
        ),

        // Notifications List (Wrapped in Expanded to fix the RenderFlex Overflow)
        Expanded(
          child: StreamBuilder<List<MarqueeNotification>>(
            stream: marqueeService.getAllNotifications(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      'Error: ${snapshot.error}',
                      style: TextStyle(color: theme.primaryTextColor),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator(color: theme.primaryTextColor));
              }

              final notifications = snapshot.data ?? [];

              if (notifications.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_off, size: 64, color: theme.secondaryTextColor),
                      const SizedBox(height: 16),
                      Text(
                        'No notifications yet',
                        style: TextStyle(color: theme.primaryTextColor, fontSize: 18),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tap "Add Message" to create one.',
                        style: TextStyle(color: theme.secondaryTextColor, fontSize: 14),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: notifications.length,
                itemBuilder: (context, index) {
                  final notification = notifications[index];
                  return _buildMarqueeCard(theme, notification, marqueeService);
                },
              );
            },
          ),
        ),
      ],
    );
  }
  Widget _buildInfoCard(BingoTheme theme, String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              color: theme.secondaryTextColor,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: theme.primaryTextColor,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  String _getTimeSlotName(TimeSlot slot) {
    switch (slot) {
      case TimeSlot.earlyMorning:
        return 'Early Morning';
      case TimeSlot.beforeLunch:
        return 'Before Lunch';
      case TimeSlot.afternoon:
        return 'Afternoon';
      case TimeSlot.evening:
        return 'Evening';
      case TimeSlot.night:
        return 'Night';
      case TimeSlot.special:
        return 'Special Time';
    }
  }

  Widget _buildMarqueeCard(BingoTheme theme, MarqueeNotification notification, MarqueeNotificationService service) {
    final iconData = MarqueeNotification.getIconFromName(notification.iconName);
    final color = notification.colorHex != null
        ? Color(int.parse('0x${notification.colorHex!}'))
        : theme.onlineButtonColor;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: Colors.white.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon, Status Row, and Controls
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(iconData, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Type and Status badges using Wrap for responsiveness
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _buildBadge(theme, _getTypeName(notification.type), _getTypeColor(notification.type)),
                          if (notification.timeSlot != null)
                            _buildBadge(theme, _getTimeSlotName(notification.timeSlot!), Colors.blue),
                          _buildBadge(theme, notification.isActive ? 'Active' : 'Inactive', notification.isActive ? Colors.green : Colors.grey),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Priority: ${notification.priority}',
                        style: TextStyle(color: theme.secondaryTextColor, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Use Transform.scale to make the switch smaller if needed
                    Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value: notification.isActive,
                        onChanged: (val) => service.toggleNotificationStatus(notification.id, val),
                        activeColor: theme.onlineButtonColor,
                      ),
                    ),
                    PopupMenuButton(
                      icon: Icon(Icons.more_vert, color: theme.iconColor, size: 20),
                      color: theme.gradientColors.last,
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          child: Text('Edit', style: TextStyle(color: theme.primaryTextColor)),
                          onTap: () => Future.delayed(Duration.zero, () => _showEditMarqueeDialog(theme, notification, service)),
                        ),
                        PopupMenuItem(
                          child: Text('Delete', style: TextStyle(color: Colors.red)),
                          onTap: () => _deleteMarquee(notification.id, service),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Message container takes full width
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                notification.message,
                style: TextStyle(
                  color: theme.primaryTextColor,
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            if (notification.startTime != null || notification.endTime != null) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.schedule, color: theme.secondaryTextColor, size: 14),
                  const SizedBox(width: 6),
                  Expanded( // Added Expanded for overflow safety
                    child: Text(
                      'Scheduled: ${notification.startTime != null ? DateFormat('MMM dd, HH:mm').format(notification.startTime!) : 'Always'} - ${notification.endTime != null ? DateFormat('MMM dd, HH:mm').format(notification.endTime!) : 'Forever'}',
                      style: TextStyle(color: theme.secondaryTextColor, fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 4),
            Text(
              'Created: ${DateFormat('MMM dd, yyyy').format(notification.createdAt)}',
              style: TextStyle(color: theme.secondaryTextColor, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
  String _getTypeName(NotificationType type) {
    switch (type) {
      case NotificationType.timeBasedAuto:
        return 'TIME-BASED';
      case NotificationType.custom:
        return 'CUSTOM';
      case NotificationType.special:
        return 'SPECIAL';
    }
  }

  Color _getTypeColor(NotificationType type) {
    switch (type) {
      case NotificationType.timeBasedAuto:
        return Colors.blue;
      case NotificationType.custom:
        return Colors.purple;
      case NotificationType.special:
        return Colors.amber;
    }
  }
  Widget _buildBadge(BingoTheme theme, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: theme.primaryTextColor,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _showAddMarqueeDialog(BingoTheme theme, MarqueeNotificationService service) {
    final messageController = TextEditingController();
    final priorityController = TextEditingController(text: '5');
    NotificationType selectedType = NotificationType.custom;
    TimeSlot? selectedTimeSlot;
    DateTime? startTime;
    DateTime? endTime;
    String selectedIcon = 'notifications_active';
    String selectedColor = 'FF2196F3';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          backgroundColor: theme.gradientColors.last,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          // Ensure it's responsive and scrollable
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Container(
            width: MediaQuery.of(context).size.width,
            constraints: BoxConstraints(
              maxWidth: 600,
              maxHeight: MediaQuery.of(context).size.height * 0.9,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Add Marquee Notification',
                          style: TextStyle(color: theme.primaryTextColor, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: theme.primaryTextColor),
                        onPressed: () => Navigator.pop(context),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1),

                // Scrollable Content
                Flexible( // Use Flexible to constrain the SingleChildScrollView height
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Type Selection
                        Text('Type:', style: TextStyle(color: theme.primaryTextColor, fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<NotificationType>(
                            segments: [
                              ButtonSegment(value: NotificationType.timeBasedAuto, label: Text('Time-Based', style: TextStyle(fontSize: 11))),
                              ButtonSegment(value: NotificationType.custom, label: Text('Custom', style: TextStyle(fontSize: 11))),
                            ],
                            selected: {selectedType},
                            onSelectionChanged: (Set<NotificationType> newSelection) {
                              setDialogState(() => selectedType = newSelection.first);
                            },
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Time Slot (only for time-based)
                        if (selectedType == NotificationType.timeBasedAuto) ...[
                          Text('Time Slot:', style: TextStyle(color: theme.primaryTextColor, fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 8),
                          _buildTimeSlotDropdown(theme, selectedTimeSlot, (val) => setDialogState(() => selectedTimeSlot = val)),
                          const SizedBox(height: 16),
                        ],

                        // Custom date range (only for custom)
                        if (selectedType == NotificationType.custom) ...[
                          Text('Schedule (Optional):', style: TextStyle(color: theme.primaryTextColor, fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 8),
                          _buildScheduleButtons(theme, startTime, endTime, setDialogState),
                          if (startTime != null || endTime != null)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () => setDialogState(() {
                                  startTime = null;
                                  endTime = null;
                                }),
                                child: Text('Clear Schedule', style: TextStyle(color: Colors.red, fontSize: 12)),
                              ),
                            ),
                          const SizedBox(height: 16),
                        ],

                        // Message
                        _buildTextField(theme, messageController, 'Message *', 'Enter your notification message...', maxLines: 3, maxLength: 200),
                        const SizedBox(height: 16),

                        // Priority
                        _buildTextField(theme, priorityController, 'Priority (higher shows first)', '', keyboardType: TextInputType.number),
                        const SizedBox(height: 16),

                        // Icon Selection
                        _buildIconSelector(theme, selectedIcon, (icon) => setDialogState(() => selectedIcon = icon)),
                        const SizedBox(height: 16),

                        // Color Selection
                        _buildColorSelector(theme, selectedColor, (color) => setDialogState(() => selectedColor = color)),
                      ],
                    ),
                  ),
                ),

                // Footer Buttons
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Expanded(child: TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: TextStyle(color: theme.secondaryTextColor)))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            if (messageController.text.trim().isEmpty) {
                              _showSnackBar('Please enter a message');
                              return;
                            }
                            if (selectedType == NotificationType.timeBasedAuto && selectedTimeSlot == null) {
                              _showSnackBar('Please select a time slot');
                              return;
                            }

                            final notification = MarqueeNotification(
                              id: '',
                              message: messageController.text.trim(),
                              type: selectedType,
                              // Ensure timeSlot/schedule fields are correctly null based on type
                              timeSlot: selectedType == NotificationType.timeBasedAuto ? selectedTimeSlot : null,
                              startTime: selectedType == NotificationType.custom ? startTime : null,
                              endTime: selectedType == NotificationType.custom ? endTime : null,
                              isActive: true,
                              priority: int.tryParse(priorityController.text) ?? 5,
                              iconName: selectedIcon,
                              colorHex: selectedColor,
                              createdAt: DateTime.now(),
                            );

                            await service.addNotification(notification);
                            if (context.mounted) Navigator.pop(context);
                            _showSnackBar('Notification added successfully');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.onlineButtonColor,
                            foregroundColor: theme.primaryTextColor,
                          ),
                          child: const Text('Add'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  void _showEditMarqueeDialog(BingoTheme theme, MarqueeNotification notification, MarqueeNotificationService service) {
    final messageController = TextEditingController(text: notification.message);
    final priorityController = TextEditingController(text: notification.priority.toString());
    NotificationType selectedType = notification.type;
    TimeSlot? selectedTimeSlot = notification.timeSlot;
    DateTime? startTime = notification.startTime;
    DateTime? endTime = notification.endTime;
    String selectedIcon = notification.iconName ?? 'auto_awesome';
    String selectedColor = notification.colorHex ?? 'FF2196F3';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          backgroundColor: theme.gradientColors.last,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          // Ensure it's responsive and scrollable
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Container(
            width: MediaQuery.of(context).size.width,
            constraints: BoxConstraints(
              maxWidth: 600,
              maxHeight: MediaQuery.of(context).size.height * 0.9,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Edit Marquee Notification',
                          style: TextStyle(color: theme.primaryTextColor, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: theme.primaryTextColor),
                        onPressed: () => Navigator.pop(context),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1),

                // Scrollable Content
                Flexible( // Use Flexible to constrain the SingleChildScrollView height
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Type Selection
                        Text('Type:', style: TextStyle(color: theme.primaryTextColor, fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<NotificationType>(
                            segments: [
                              ButtonSegment(value: NotificationType.timeBasedAuto, label: Text('Time-Based', style: TextStyle(fontSize: 11))),
                              ButtonSegment(value: NotificationType.custom, label: Text('Custom', style: TextStyle(fontSize: 11))),
                            ],
                            selected: {selectedType},
                            onSelectionChanged: (Set<NotificationType> newSelection) {
                              setDialogState(() {
                                selectedType = newSelection.first;
                                // Reset unused fields when switching type
                                if (selectedType == NotificationType.custom) {
                                  selectedTimeSlot = null;
                                } else {
                                  startTime = null;
                                  endTime = null;
                                }
                              });
                            },
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Time Slot (only for time-based)
                        if (selectedType == NotificationType.timeBasedAuto) ...[
                          Text('Time Slot:', style: TextStyle(color: theme.primaryTextColor, fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 8),
                          _buildTimeSlotDropdown(theme, selectedTimeSlot, (val) => setDialogState(() => selectedTimeSlot = val)),
                          const SizedBox(height: 16),
                        ],

                        // Custom date range (only for custom)
                        if (selectedType == NotificationType.custom) ...[
                          Text('Schedule (Optional):', style: TextStyle(color: theme.primaryTextColor, fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 8),
                          _buildScheduleButtons(theme, startTime, endTime, setDialogState, initialStartTime: notification.startTime, initialEndTime: notification.endTime),
                          if (startTime != null || endTime != null)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () => setDialogState(() {
                                  startTime = null;
                                  endTime = null;
                                }),
                                child: Text('Clear Schedule', style: TextStyle(color: Colors.red, fontSize: 12)),
                              ),
                            ),
                          const SizedBox(height: 16),
                        ],

                        // Message
                        _buildTextField(theme, messageController, 'Message *', 'Enter your notification message...', maxLines: 3, maxLength: 200),
                        const SizedBox(height: 16),

                        // Priority
                        _buildTextField(theme, priorityController, 'Priority (higher shows first)', '', keyboardType: TextInputType.number),
                        const SizedBox(height: 16),

                        // Icon Selection
                        _buildIconSelector(theme, selectedIcon, (icon) => setDialogState(() => selectedIcon = icon)),
                        const SizedBox(height: 16),

                        // Color Selection
                        _buildColorSelector(theme, selectedColor, (color) => setDialogState(() => selectedColor = color)),
                      ],
                    ),
                  ),
                ),

                // Footer Buttons
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Expanded(child: TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: TextStyle(color: theme.secondaryTextColor)))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            if (messageController.text.trim().isEmpty) {
                              _showSnackBar('Please enter a message');
                              return;
                            }
                            if (selectedType == NotificationType.timeBasedAuto && selectedTimeSlot == null) {
                              _showSnackBar('Please select a time slot');
                              return;
                            }

                            // Update notification logic
                            await service.updateNotification(notification.id, {
                              'message': messageController.text.trim(),
                              'type': selectedType.toString().split('.').last,
                              'priority': int.tryParse(priorityController.text) ?? notification.priority,
                              'iconName': selectedIcon,
                              'colorHex': selectedColor,
                              'timeSlot': selectedType == NotificationType.timeBasedAuto ? selectedTimeSlot?.toString().split('.').last : null,
                              'startTime': selectedType == NotificationType.custom && startTime != null ? Timestamp.fromDate(startTime!) : null,
                              'endTime': selectedType == NotificationType.custom && endTime != null ? Timestamp.fromDate(endTime!) : null,
                            });

                            if (context.mounted) Navigator.pop(context);
                            _showSnackBar('Notification updated successfully');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.onlineButtonColor,
                            foregroundColor: theme.primaryTextColor,
                          ),
                          child: const Text('Update'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  Future<void> _deleteMarquee(String id, MarqueeNotificationService service) async {
    await service.deleteNotification(id);
    _showSnackBar('Notification deleted');
  }
  // Helper widget builder for Dropdown (Time Slot)
  Widget _buildTimeSlotDropdown(BingoTheme theme, TimeSlot? selectedTimeSlot, ValueChanged<TimeSlot?> onChanged) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: theme.secondaryTextColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButton<TimeSlot>(
        value: selectedTimeSlot,
        hint: Text('Select Time Slot', style: TextStyle(color: theme.secondaryTextColor)),
        dropdownColor: theme.gradientColors.last,
        isExpanded: true,
        underline: const SizedBox(),
        items: TimeSlot.values.map((slot) {
          return DropdownMenuItem(
            value: slot,
            child: Text(_getTimeSlotName(slot), style: TextStyle(color: theme.primaryTextColor, fontSize: 14)),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }
  // Helper widget builder for Schedule Buttons
  Widget _buildScheduleButtons(BingoTheme theme, DateTime? startTime, DateTime? endTime, StateSetter setDialogState, {DateTime? initialStartTime, DateTime? initialEndTime}) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.calendar_today, size: 16),
            label: Text(
              startTime != null ? DateFormat('MMM dd, HH:mm').format(startTime!) : 'Start Time',
              style: const TextStyle(fontSize: 12),
            ),
            onPressed: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: startTime ?? initialStartTime ?? DateTime.now(),
                firstDate: DateTime.now().subtract(const Duration(days: 365)),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (date != null) {
                final time = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay.fromDateTime(startTime ?? DateTime.now()),
                );
                if (time != null) {
                  setDialogState(() {
                    startTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                  });
                }
              }
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.primaryTextColor,
              side: BorderSide(color: theme.secondaryTextColor),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.calendar_today, size: 16),
            label: Text(
              endTime != null ? DateFormat('MMM dd, HH:mm').format(endTime!) : 'End Time',
              style: const TextStyle(fontSize: 12),
            ),
            onPressed: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: endTime ?? initialEndTime ?? DateTime.now().add(const Duration(days: 1)),
                firstDate: startTime ?? DateTime.now().subtract(const Duration(days: 365)),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (date != null) {
                final time = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay.fromDateTime(endTime ?? DateTime.now()),
                );
                if (time != null) {
                  setDialogState(() {
                    endTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                  });
                }
              }
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.primaryTextColor,
              side: BorderSide(color: theme.secondaryTextColor),
            ),
          ),
        ),
      ],
    );
  }
  Widget _buildTextField(BingoTheme theme, TextEditingController controller, String label, String hint, {int maxLines = 1, int? maxLength, TextInputType keyboardType = TextInputType.text}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: TextStyle(color: theme.primaryTextColor, fontSize: 14),
      maxLines: maxLines,
      maxLength: maxLength,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: theme.secondaryTextColor, fontSize: 14),
        hintText: hint,
        hintStyle: TextStyle(color: theme.secondaryTextColor.withOpacity(0.5), fontSize: 13),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: theme.secondaryTextColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: theme.onlineButtonColor),
        ),
        contentPadding: const EdgeInsets.all(12),
      ),
    );
  }
  Widget _buildIconSelector(BingoTheme theme, String selectedIcon, ValueChanged<String> onSelected) {
    const icons = [
      'notifications_active', 'wb_sunny', 'nights_stay', 'restaurant', 'coffee', 'bedtime',
      'favorite', 'celebration', 'auto_awesome', 'wb_twilight', 'self_improvement'
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Icon:', style: TextStyle(color: theme.primaryTextColor, fontWeight: FontWeight.bold, fontSize: 14)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: icons.map((icon) {
            final isSelected = icon == selectedIcon;
            return GestureDetector(
              onTap: () => onSelected(icon),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isSelected ? theme.onlineButtonColor.withOpacity(0.3) : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? theme.onlineButtonColor : theme.secondaryTextColor,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  MarqueeNotification.getIconFromName(icon),
                  color: theme.primaryTextColor,
                  size: 22,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
  // Helper widget builder for Color Selector
  Widget _buildColorSelector(BingoTheme theme, String selectedColor, ValueChanged<String> onSelected) {
    const colors = [
      'FF2196F3', 'FFF44336', 'FF4CAF50', 'FFFF9800',
      'FF9C27B0', 'FF00BCD4', 'FFFF5722', 'FFFFD700'
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Color:', style: TextStyle(color: theme.primaryTextColor, fontWeight: FontWeight.bold, fontSize: 14)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: colors.map((color) {
            final isSelected = color == selectedColor;
            return GestureDetector(
              onTap: () => onSelected(color),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Color(int.parse('0x$color')),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? Colors.white : Colors.transparent,
                    width: 3,
                  ),
                ),
                child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
  Future<void> _initializeMarqueeNotifications() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Initialize Marquee Notifications?'),
        content: const Text(
          'This will add default time-based notifications.\n\n'
              'Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Initialize'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      await MarqueeNotificationService().initializeDefaultNotifications();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Marquee notifications initialized!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  // Keep all your existing Users and Recent Games view methods
  Widget _buildUsersView(BingoTheme theme) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('users').orderBy('lastGameAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}', style: TextStyle(color: theme.primaryTextColor)));
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: theme.primaryTextColor));
        }
        final users = snapshot.data?.docs ?? [];
        if (users.isEmpty) {
          return Center(child: Text('No users found', style: TextStyle(color: theme.primaryTextColor, fontSize: 18)));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: users.length,
          itemBuilder: (context, index) {
            final userData = users[index].data() as Map<String, dynamic>;
            final userId = users[index].id;
            return _buildUserCard(theme, userId, userData);
          },
        );
      },
    );
  }

  Widget _buildUserCard(BingoTheme theme, String userId, Map<String, dynamic> userData) {
    final displayName = userData['displayName'] ?? 'Unknown';
    final email = userData['email'] ?? 'No email';
    final wins = userData['wins'] ?? 0;
    final losses = userData['losses'] ?? 0;
    final gamesPlayed = userData['gamesPlayed'] ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: Colors.white.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: theme.onlineButtonColor,
          child: Text(
            displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
            style: TextStyle(color: theme.primaryTextColor, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          displayName,
          style: TextStyle(color: theme.primaryTextColor, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(email, style: TextStyle(color: theme.secondaryTextColor, fontSize: 12)),
            const SizedBox(height: 4),
            Text(
              'Games: $gamesPlayed | Wins: $wins | Losses: $losses',
              style: TextStyle(color: theme.secondaryTextColor, fontSize: 12),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: _buildUserGameHistory(theme, userId),
          ),
        ],
      ),
    );
  }

  Widget _buildUserGameHistory(BingoTheme theme, String userId) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('users')
          .doc(userId)
          .collection('game_history')
          .orderBy('completedAt', descending: true)
          .limit(10)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('Error loading games', style: TextStyle(color: Colors.red));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final games = snapshot.data?.docs ?? [];

        if (games.isEmpty) {
          return Text('No games played', style: TextStyle(color: theme.secondaryTextColor));
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent Games:',
              style: TextStyle(
                color: theme.primaryTextColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            ...games.map((game) {
              final gameData = game.data() as Map<String, dynamic>;
              return _buildGameItemForUser(theme, game.id, gameData, userId);
            }).toList(),
          ],
        );
      },
    );
  }

  Widget _buildGameItemForUser(BingoTheme theme, String gameId, Map<String, dynamic> gameData, String userId) {
    final isWinner = gameData['isWinner'] ?? false;
    final winnerName = gameData['winnerName'] ?? 'Unknown';
    final gameMode = gameData['gameMode'] ?? 'Unknown';
    final completedAt = gameData['completedAt'] as Timestamp?;
    final dateStr = completedAt != null
        ? DateFormat('MMM dd, yyyy HH:mm').format(completedAt.toDate())
        : 'Unknown date';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isWinner ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isWinner ? Colors.green.withOpacity(0.5) : Colors.red.withOpacity(0.5),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isWinner ? Icons.emoji_events : Icons.close,
            color: isWinner ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$gameMode - ${isWinner ? "Won" : "Lost"}',
                  style: TextStyle(color: theme.primaryTextColor, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Winner: $winnerName',
                  style: TextStyle(color: theme.secondaryTextColor, fontSize: 12),
                ),
                Text(dateStr, style: TextStyle(color: theme.secondaryTextColor, fontSize: 11)),
              ],
            ),
          ),
          PopupMenuButton(
            icon: Icon(Icons.more_vert, color: theme.iconColor),
            color: theme.gradientColors.last,
            itemBuilder: (context) => [
              PopupMenuItem(
                child: Text('Change Winner', style: TextStyle(color: theme.primaryTextColor)),
                onTap: () => _showChangeWinnerDialog(theme, gameId, gameData, userId),
              ),
              PopupMenuItem(
                child: Text('Delete Game', style: TextStyle(color: Colors.red)),
                onTap: () => _deleteGame(gameId, userId),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecentGamesView(BingoTheme theme) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('game_history').orderBy('completedAt', descending: true).limit(50).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Error: ${snapshot.error}', style: TextStyle(color: theme.primaryTextColor)),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: theme.primaryTextColor));
        }

        final games = snapshot.data?.docs ?? [];

        if (games.isEmpty) {
          return Center(
            child: Text('No games found', style: TextStyle(color: theme.primaryTextColor, fontSize: 18)),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: games.length,
          itemBuilder: (context, index) {
            final gameData = games[index].data() as Map<String, dynamic>;
            final gameId = games[index].id;
            return _buildRecentGameCard(theme, gameId, gameData);
          },
        );
      },
    );
  }

  Widget _buildRecentGameCard(BingoTheme theme, String gameId, Map<String, dynamic> gameData) {
    final winnerName = gameData['winnerName'] ?? 'Unknown';
    final winnerId = gameData['winnerId'] ?? '';
    final gameMode = gameData['gameMode'] ?? 'Unknown';
    final totalRounds = gameData['totalRounds'] ?? 0;
    final abandoned = gameData['abandoned'] ?? false;
    final completedAt = gameData['completedAt'] as Timestamp?;
    final dateStr = completedAt != null
        ? DateFormat('MMM dd, yyyy HH:mm').format(completedAt.toDate())
        : 'Unknown date';
    final players = (gameData['players'] as List<dynamic>?)?.map((p) => p as Map<String, dynamic>).toList() ?? [];

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: Colors.white.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: abandoned ? Colors.grey.withOpacity(0.3) : Colors.green.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    abandoned ? 'Abandoned' : 'Completed',
                    style: TextStyle(color: theme.primaryTextColor, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 8),
                Text(gameMode, style: TextStyle(color: theme.secondaryTextColor)),
                const Spacer(),
                PopupMenuButton(
                  icon: Icon(Icons.more_vert, color: theme.iconColor),
                  color: theme.gradientColors.last,
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      child: Text('Change Winner', style: TextStyle(color: theme.primaryTextColor)),
                      onTap: () => _showChangeWinnerDialog(theme, gameId, gameData, winnerId),
                    ),
                    PopupMenuItem(
                      child: Text('Delete Game', style: TextStyle(color: Colors.red)),
                      onTap: () => _deleteGameFromAllPlayers(gameId, players),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (!abandoned)
              Text(
                'Winner: $winnerName',
                style: TextStyle(color: theme.primaryTextColor, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            const SizedBox(height: 8),
            Text('Rounds: $totalRounds', style: TextStyle(color: theme.secondaryTextColor)),
            Text('Date: $dateStr', style: TextStyle(color: theme.secondaryTextColor, fontSize: 12)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: players.map((player) {
                final playerName = player['userName'] ?? 'Unknown';
                final playerWins = player['finalWins'] ?? 0;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$playerName ($playerWins)',
                    style: TextStyle(color: theme.primaryTextColor, fontSize: 12),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  void _showChangeWinnerDialog(BingoTheme theme, String gameId, Map<String, dynamic> gameData, String currentWinnerId) {
    final players = (gameData['players'] as List<dynamic>?)?.map((p) => p as Map<String, dynamic>).toList() ?? [];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.gradientColors.last,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Change Winner', style: TextStyle(color: theme.primaryTextColor)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: players.map((player) {
            final playerId = player['userId'] ?? '';
            final playerName = player['userName'] ?? 'Unknown';
            final isCurrentWinner = playerId == gameData['winnerId'];

            return ListTile(
              leading: Icon(
                isCurrentWinner ? Icons.emoji_events : Icons.person,
                color: isCurrentWinner ? Colors.amber : theme.iconColor,
              ),
              title: Text(playerName, style: TextStyle(color: theme.primaryTextColor)),
              trailing: isCurrentWinner
                  ? Text('Current', style: TextStyle(color: Colors.amber))
                  : null,
              onTap: () {
                Navigator.pop(context);
                _changeWinner(gameId, playerId, playerName, gameData);
              },
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: theme.primaryTextColor)),
          ),
        ],
      ),
    );
  }

  Future<void> _changeWinner(String gameId, String newWinnerId, String newWinnerName, Map<String, dynamic> gameData) async {
    try {
      final oldWinnerId = gameData['winnerId'];
      final players = (gameData['players'] as List<dynamic>?)?.map((p) => p as Map<String, dynamic>).toList() ?? [];

      // Update global game_history
      await _firestore.collection('game_history').doc(gameId).update({
        'winnerId': newWinnerId,
        'winnerName': newWinnerName,
      });

      // Update each player's game_history subcollection
      for (final player in players) {
        final playerId = player['userId'];
        final isWinner = playerId == newWinnerId;

        await _firestore
            .collection('users')
            .doc(playerId)
            .collection('game_history')
            .doc(gameId)
            .update({'isWinner': isWinner, 'winnerId': newWinnerId, 'winnerName': newWinnerName});
      }

      // Update user stats
      if (oldWinnerId != newWinnerId) {
        // Decrease old winner's wins
        await _firestore.collection('users').doc(oldWinnerId).update({
          'wins': FieldValue.increment(-1),
          'losses': FieldValue.increment(1),
        });

        // Increase new winner's wins
        await _firestore.collection('users').doc(newWinnerId).update({
          'wins': FieldValue.increment(1),
          'losses': FieldValue.increment(-1),
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Winner changed to $newWinnerName')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deleteGame(String gameId, String userId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('game_history')
          .doc(gameId)
          .delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Game deleted')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deleteGameFromAllPlayers(String gameId, List<Map<String, dynamic>> players) async {
    try {
      // Delete from global game_history
      await _firestore.collection('game_history').doc(gameId).delete();

      // Delete from each player's subcollection
      for (final player in players) {
        final playerId = player['userId'];
        await _firestore
            .collection('users')
            .doc(playerId)
            .collection('game_history')
            .doc(gameId)
            .delete();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Game deleted from all players')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}