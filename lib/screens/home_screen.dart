import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../utils/app_colors.dart';
import '../models/coffee_model.dart';
import '../widgets/coffee_card.dart';
import '../services/database_service.dart';
import '../providers/favorites_provider.dart';
import '../providers/settings_provider.dart';
import 'chai_brew_simulator.dart';
import 'details_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<String> categories = ['All', 'Chai', 'Espresso', 'Latte', 'Kahwa', 'Cappuccino', 'Macchiato', 'Favorites'];
  int activeCategory = 0;
  final DatabaseService _dbService = DatabaseService();
  String _searchQuery = "";

  String _sortBy = "rating";

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return "Good morning ☕";
    if (hour < 17) return "Good afternoon ☀️";
    return "Good evening 🌙";
  }

  void _triggerHaptic(BuildContext context) {
    if (context.read<SettingsProvider>().hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final favoritesProvider = Provider.of<FavoritesProvider>(context);
    final bool isFavTab = categories[activeCategory] == 'Favorites';
    final Stream<List<Coffee>> activeStream = isFavTab
        ? _dbService.getCoffees().map((list) => list.where((c) => favoritesProvider.isFavorite(c.id)).toList())
        : _dbService.getCoffeesByCategory(categories[activeCategory]);

    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot?>(
          stream: _dbService.getUserProfile(),
          builder: (context, userSnapshot) {
            final userData = userSnapshot.data?.data() as Map<String, dynamic>? ?? {};
            final userName = userData['name'] ?? FirebaseAuth.instance.currentUser?.displayName ?? "Guest";
            final walletBalance = (userData['walletBalance'] ?? 0.0).toDouble();

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // Top Header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_getGreeting(), style: const TextStyle(color: AppColors.greyColor, fontSize: 13, fontWeight: FontWeight.w500)),
                              const SizedBox(height: 4),
                              Text(
                                "Master $userName",
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22, letterSpacing: 0.5),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        _buildHeaderActions(walletBalance),
                      ],
                    ),
                  ),
                ),

                // Search Bar
                SliverToBoxAdapter(child: _buildSearchSection()),

                // Executive Highlights Section
                SliverToBoxAdapter(child: _buildHighlightsSection()),

                // Banners
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      const SizedBox(height: 25),
                      _buildPromoBanner(),
                      const SizedBox(height: 15),
                      _buildBrewSimulatorBanner(),
                      const SizedBox(height: 30),
                      _buildCategoryList(),
                      const SizedBox(height: 25),
                    ],
                  ),
                ),

                // Product Grid
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  sliver: StreamBuilder<List<Coffee>>(
                    stream: activeStream,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return SliverGrid(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 18,
                            crossAxisSpacing: 18,
                            childAspectRatio: 0.62,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => _buildShimmerCard(),
                            childCount: 4,
                          ),
                        );
                      }
                      
                      var coffees = snapshot.data ?? [];
                      if (_searchQuery.isNotEmpty) {
                        coffees = coffees.where((c) => c.name.toLowerCase().contains(_searchQuery) || c.description.toLowerCase().contains(_searchQuery)).toList();
                      }
                      
                      if (_sortBy == "rating") {
                        coffees.sort((a, b) => b.rating.compareTo(a.rating));
                      } else if (_sortBy == "price_asc") {
                        coffees.sort((a, b) => a.price.compareTo(b.price));
                      } else if (_sortBy == "price_desc") {
                        coffees.sort((a, b) => b.price.compareTo(a.price));
                      }

                      if (coffees.isEmpty) {
                        return SliverToBoxAdapter(
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 60),
                              child: Column(
                                children: [
                                  Icon(Icons.coffee_outlined, size: 60, color: AppColors.greyColor.withValues(alpha: 0.2)),
                                  const SizedBox(height: 16),
                                  Text(isFavTab ? "No favorites yet." : "No matches found.", style: const TextStyle(color: AppColors.greyColor)),
                                ],
                              ),
                            ),
                          ),
                        );
                      }

                      return SliverGrid(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 18,
                          crossAxisSpacing: 18,
                          childAspectRatio: 0.62,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => CoffeeCard(coffee: coffees[index]),
                          childCount: coffees.length,
                        ),
                      );
                    },
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeaderActions(double balance) {
    return Row(
      children: [
        _buildWalletHeader(balance),
        const SizedBox(width: 12),
        _buildNotificationIcon(),
      ],
    );
  }

  Widget _buildNotificationIcon() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _dbService.getNotifications(),
      builder: (context, snapshot) {
        final unreadCount = snapshot.data?.where((n) => n['isRead'] == false).length ?? 0;
        return GestureDetector(
          onTap: () {
            _triggerHaptic(context);
            Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
          },
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceColor,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
            ),
            child: Stack(
              children: [
                const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 22),
                if (unreadCount > 0)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                    ),
                  ),
              ],
            ),
          ),
        );
      }
    );
  }

  Widget _buildWalletHeader(double balance) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.account_balance_wallet_rounded, color: AppColors.primaryColor, size: 18),
          const SizedBox(width: 8),
          Text(
            "Rs. ${balance.toStringAsFixed(0)}",
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 20, 24, 12),
          child: Text("Executive Best Sellers", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 0.5, color: Colors.white)),
        ),
        SizedBox(
          height: 180,
          child: StreamBuilder<List<Coffee>>(
            stream: _dbService.getCoffees(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox.shrink();
              final items = snapshot.data!.where((c) => c.rating >= 4.8).take(5).toList();
              return ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final coffee = items[index];
                  return GestureDetector(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailsScreen(coffee: coffee))),
                    child: Container(
                      width: 140,
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceColor,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.03)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: CachedNetworkImage(
                                imageUrl: coffee.imageUrl, 
                                fit: BoxFit.cover, 
                                width: double.infinity,
                                placeholder: (context, url) => Shimmer.fromColors(
                                  baseColor: AppColors.secondaryColor,
                                  highlightColor: AppColors.surfaceColor,
                                  child: Container(color: Colors.white),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(coffee.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text(coffee.category, style: const TextStyle(fontSize: 10, color: AppColors.greyColor)),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSearchSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
              ),
              child: TextField(
                onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
                style: const TextStyle(fontSize: 15, color: Colors.white),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded, color: AppColors.greyColor, size: 22),
                  hintText: 'Search for luxury blends...',
                  hintStyle: const TextStyle(color: AppColors.greyColor, fontSize: 14),
                  filled: true,
                  fillColor: AppColors.surfaceColor,
                  contentPadding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _buildFilterButton(),
        ],
      ),
    );
  }

  Widget _buildFilterButton() {
    return GestureDetector(
      onTap: () {
        _triggerHaptic(context);
        _openFilterBottomSheet();
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.primaryColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: AppColors.primaryColor.withValues(alpha: 0.4), blurRadius: 15, offset: const Offset(0, 5))],
        ),
        child: const Icon(Icons.tune_rounded, color: Colors.white, size: 24),
      ),
    );
  }

  void _openFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
              decoration: BoxDecoration(
                color: AppColors.backgroundColor.withValues(alpha: 0.95),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(10)))),
                  const SizedBox(height: 30),
                  const Text("Custom Experience", style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
                  const SizedBox(height: 24),
                  _filterTitle("Sort Results By"),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _choiceChip("Expert Rating", _sortBy == "rating", () => setModalState(() => _sortBy = "rating")),
                      _choiceChip("Price: Low", _sortBy == "price_asc", () => setModalState(() => _sortBy = "price_asc")),
                      _choiceChip("Price: High", _sortBy == "price_desc", () => setModalState(() => _sortBy = "price_desc")),
                    ],
                  ),
                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton(
                      onPressed: () { 
                        _triggerHaptic(context);
                        setState(() {}); 
                        Navigator.pop(context); 
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
                      child: const Text("Apply Preferences", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _filterTitle(String t) => Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(t.toUpperCase(), style: const TextStyle(color: AppColors.primaryColor, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.5)));

  Widget _choiceChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryColor : AppColors.surfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? AppColors.primaryColor : Colors.white.withValues(alpha: 0.05)),
        ),
        child: Text(label, style: TextStyle(color: selected ? Colors.white : AppColors.greyColor, fontSize: 13, fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
      ),
    );
  }

  Widget _buildPromoBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Container(
        height: 160,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          image: const DecorationImage(
            image: CachedNetworkImageProvider('https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=800&q=80'),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(colors: [Colors.black.withValues(alpha: 0.85), Colors.transparent], begin: Alignment.centerLeft, end: Alignment.centerRight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(10)), child: const Text('PROMO', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1))),
              const SizedBox(height: 12),
              const Text('Complimentary Saffron\nTopping Today!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBrewSimulatorBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.mediumImpact();
          Navigator.push(context, MaterialPageRoute(builder: (context) => const ChaiBrewSimulatorScreen()));
        },
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF3E2723), Color(0xFF5D4037)]),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 15, offset: const Offset(0, 8))],
          ),
          child: Row(
            children: [
              Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white12, shape: BoxShape.circle), child: const Icon(Icons.auto_awesome, color: Colors.white, size: 26)),
              const SizedBox(width: 18),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("INTERACTIVE EXPERIENCE", style: TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                    SizedBox(height: 4),
                    Text("The Virtual Brew Lab 🍵", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryList() {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          bool isActive = activeCategory == index;
          return GestureDetector(
            onTap: () {
              _triggerHaptic(context);
              setState(() => activeCategory = index);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: EdgeInsets.only(left: index == 0 ? 24 : 12, right: index == categories.length - 1 ? 24 : 0),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                color: isActive ? AppColors.primaryColor : AppColors.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                boxShadow: isActive ? [BoxShadow(color: AppColors.primaryColor.withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 4))] : null,
              ),
              alignment: Alignment.center,
              child: Text(
                categories[index],
                style: TextStyle(color: isActive ? Colors.white : AppColors.greyColor, fontWeight: isActive ? FontWeight.w900 : FontWeight.w600, fontSize: 13),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildShimmerCard() {
    return Shimmer.fromColors(
      baseColor: AppColors.surfaceColor,
      highlightColor: AppColors.secondaryColor,
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}
