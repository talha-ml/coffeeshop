import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/coffee_model.dart';
import '../utils/app_colors.dart';
import '../providers/cart_provider.dart';
import '../providers/favorites_provider.dart';
import '../services/database_service.dart';

class DetailsScreen extends StatefulWidget {
  final Coffee coffee;
  const DetailsScreen({super.key, required this.coffee});

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  String _selectedSize = 'M';
  final List<String> _selectedAddOns = [];
  final DatabaseService _dbService = DatabaseService();

  final List<Map<String, dynamic>> _addOnOptions = [
    {'name': 'Extra Aroma', 'price': 40.0, 'icon': Icons.eco_outlined},
    {'name': 'Creamy Milk', 'price': 80.0, 'icon': Icons.water_drop_outlined},
    {'name': 'Gold Flakes', 'price': 120.0, 'icon': Icons.star_border_outlined},
  ];

  double get _calculatedPrice {
    double price = widget.coffee.price;
    if (_selectedSize == 'S') price -= 50.0;
    if (_selectedSize == 'L') price += 100.0;

    for (var addOn in _selectedAddOns) {
      final option = _addOnOptions.firstWhere((element) => element['name'] == addOn);
      price += option['price'] as double;
    }
    return price;
  }

  void _toggleAddOn(String name) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedAddOns.contains(name)) {
        _selectedAddOns.remove(name);
      } else {
        _selectedAddOns.add(name);
      }
    });
  }

  void _showReviewDialog() {
    final commentController = TextEditingController();
    double userRating = 5.0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            top: 24, left: 24, right: 24,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surfaceColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Rate your Experience", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) => IconButton(
                  icon: Icon(
                    index < userRating ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: Colors.orange, size: 32,
                  ),
                  onPressed: () => setModalState(() => userRating = index + 1.0),
                )),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: commentController,
                maxLines: 3,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: "Write your review...",
                  hintStyle: const TextStyle(color: AppColors.greyColor),
                  filled: true,
                  fillColor: AppColors.backgroundColor,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () async {
                    if (commentController.text.isEmpty) return;
                    HapticFeedback.mediumImpact();
                    
                    String name = "Guest";
                    try {
                      final profile = await _dbService.getUserProfile().first.timeout(
                        const Duration(seconds: 1),
                      );
                      name = (profile?.data() as Map?)?['name'] ?? "Guest";
                    } catch (_) {}

                    if (name == "Guest") {
                      try {
                        final prefs = await SharedPreferences.getInstance();
                        name = prefs.getString('last_user_name') ?? "Guest";
                      } catch (_) {}
                    }
                    
                    await _dbService.addReview(widget.coffee.id, name, userRating, commentController.text);
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Thank you for your feedback! ✨")));
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  child: const Text("Submit Review", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final favoritesProvider = Provider.of<FavoritesProvider>(context);
    final isLiked = favoritesProvider.isFavorite(widget.coffee.id);

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: Stack(
        children: [
          // Background Hero Image
          Positioned(
            top: 0, left: 0, right: 0,
            height: MediaQuery.of(context).size.height * 0.45,
            child: Hero(
              tag: 'coffee_image_${widget.coffee.id}',
              child: CachedNetworkImage(
                imageUrl: widget.coffee.imageUrl,
                fit: BoxFit.cover,
                errorWidget: (context, url, error) => Container(
                  color: AppColors.secondaryColor,
                  child: const Icon(Icons.coffee, size: 80, color: AppColors.primaryColor),
                ),
              ),
            ),
          ),
          
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Colors.black.withValues(alpha: 0.3), Colors.transparent, AppColors.backgroundColor],
                  stops: const [0.0, 0.4, 0.45],
                ),
              ),
            ),
          ),

          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              const SliverToBoxAdapter(child: SizedBox(height: 40)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _circularIconButton(Icons.arrow_back_ios_new, () => Navigator.pop(context)),
                      _circularIconButton(
                        isLiked ? Icons.favorite : Icons.favorite_border,
                        () {
                          HapticFeedback.mediumImpact();
                          favoritesProvider.toggleFavorite(widget.coffee.id);
                        },
                        iconColor: isLiked ? Colors.redAccent : Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(child: SizedBox(height: MediaQuery.of(context).size.height * 0.28)),
              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(24, 30, 24, 30),
                  decoration: const BoxDecoration(
                    color: AppColors.backgroundColor,
                    borderRadius: BorderRadius.only(topLeft: Radius.circular(40), topRight: Radius.circular(40)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 25),
                      _buildSectionTitle("Description"),
                      const SizedBox(height: 10),
                      Text(
                        widget.coffee.description,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.6), height: 1.6, fontSize: 14),
                      ),
                      const SizedBox(height: 30),
                      _buildSectionTitle("Select Size"),
                      const SizedBox(height: 15),
                      _buildSizeSelector(),
                      const SizedBox(height: 30),
                      _buildSectionTitle("Gourmet Add-ons"),
                      const SizedBox(height: 15),
                      ..._addOnOptions.map((opt) => _buildAddOnTile(opt)),
                      const SizedBox(height: 30),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildSectionTitle("Guest Reviews"),
                          TextButton.icon(
                            onPressed: _showReviewDialog,
                            icon: const Icon(Icons.edit_note, color: AppColors.primaryColor, size: 20),
                            label: const Text("Write", style: TextStyle(color: AppColors.primaryColor, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      _buildReviewSection(),
                      const SizedBox(height: 120),
                    ],
                  ),
                ),
              ),
            ],
          ),
          _buildBottomAction(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.coffee.name, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
              const SizedBox(height: 4),
              Text(widget.coffee.category, style: const TextStyle(color: AppColors.primaryColor, fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.surfaceColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withValues(alpha: 0.05))),
          child: Column(
            children: [
              const Icon(Icons.star_rounded, color: Color(0xFFD17842), size: 24),
              Text(widget.coffee.rating.toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white));
  }

  Widget _buildSizeSelector() {
    return Row(
      children: ['S', 'M', 'L'].map((size) {
        bool isSel = _selectedSize == size;
        return Expanded(
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedSize = size);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: EdgeInsets.only(right: size == 'L' ? 0 : 12),
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: isSel ? AppColors.primaryColor.withValues(alpha: 0.12) : AppColors.surfaceColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isSel ? AppColors.primaryColor : Colors.white.withValues(alpha: 0.04), width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(size, style: TextStyle(color: isSel ? AppColors.primaryColor : Colors.white60, fontWeight: FontWeight.w900, fontSize: 17)),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAddOnTile(Map<String, dynamic> opt) {
    bool isSel = _selectedAddOns.contains(opt['name']);
    return GestureDetector(
      onTap: () => _toggleAddOn(opt['name']),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isSel ? AppColors.primaryColor.withValues(alpha: 0.1) : AppColors.surfaceColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: isSel ? AppColors.primaryColor : Colors.white10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(children: [
              Icon(opt['icon'], color: isSel ? AppColors.primaryColor : AppColors.greyColor, size: 22),
              const SizedBox(width: 16),
              Text(opt['name'], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
            ]),
            Text("+Rs. ${opt['price'].toStringAsFixed(0)}", style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.primaryColor)),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewSection() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _dbService.getCoffeeReviews(widget.coffee.id),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(color: AppColors.surfaceColor, borderRadius: BorderRadius.circular(24)),
            child: const Center(child: Text("Share your thoughts with the community.", style: TextStyle(color: AppColors.greyColor, fontSize: 12))),
          );
        }
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final review = snapshot.data![index];
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: AppColors.surfaceColor, borderRadius: BorderRadius.circular(24)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(review['userName'] ?? "Guest", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Row(children: List.generate(5, (i) => Icon(Icons.star_rounded, size: 12, color: i < (review['rating'] ?? 5) ? Colors.orange : Colors.white12))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(review['comment'] ?? "", style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 13)),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBottomAction() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 34),
            decoration: BoxDecoration(
              color: AppColors.surfaceColor.withValues(alpha: 0.85),
              border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Investment", style: TextStyle(color: AppColors.greyColor, fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text("Rs. ${_calculatedPrice.toStringAsFixed(0)}", style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.primaryColor)),
                  ],
                ),
                SizedBox(
                  height: 60,
                  width: MediaQuery.of(context).size.width * 0.52,
                  child: ElevatedButton(
                    onPressed: () {
                      HapticFeedback.heavyImpact();
                      context.read<CartProvider>().addToCart(widget.coffee, size: _selectedSize, addOns: _selectedAddOns, customUnitPrice: _calculatedPrice);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text("Premium selection added! ☕"), behavior: SnackBarBehavior.floating, backgroundColor: AppColors.primaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), elevation: 12, shadowColor: AppColors.primaryColor.withValues(alpha: 0.4)),
                    child: const Text("Add to Bag", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _circularIconButton(IconData icon, VoidCallback onTap, {Color iconColor = Colors.white}) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(18)), child: Icon(icon, color: iconColor, size: 22)),
        ),
      ),
    );
  }
}
