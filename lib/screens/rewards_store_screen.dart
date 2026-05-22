import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/database_service.dart';
import '../utils/app_colors.dart';
import '../providers/settings_provider.dart';

class RewardsStoreScreen extends StatelessWidget {
  const RewardsStoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final DatabaseService dbService = DatabaseService();

    return StreamBuilder<DocumentSnapshot?>(
      stream: dbService.getUserProfile(),
      builder: (context, userSnapshot) {
        final userData = userSnapshot.data?.data() as Map<String, dynamic>? ?? {};
        final int userBeans = userData['beans'] ?? 0;

        return Scaffold(
          backgroundColor: AppColors.backgroundColor,
          appBar: AppBar(
            title: const Text("Executive Rewards", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1)),
            centerTitle: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
          ),
          body: Column(
            children: [
              _buildBeanBalanceHeader(userBeans),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _sectionTitle("Redeem for Vouchers"),
                    const SizedBox(height: 16),
                    _rewardTile(
                      context,
                      dbService,
                      title: "Rs. 200 Discount Voucher",
                      cost: 400,
                      discount: 200.0,
                      userBeans: userBeans,
                      icon: Icons.confirmation_number_rounded,
                    ),
                    _rewardTile(
                      context,
                      dbService,
                      title: "Rs. 500 Luxury Credit",
                      cost: 900,
                      discount: 500.0,
                      userBeans: userBeans,
                      icon: Icons.card_membership_rounded,
                    ),
                    _rewardTile(
                      context,
                      dbService,
                      title: "1-Month VIP Priority",
                      cost: 1500,
                      discount: 1000.0,
                      userBeans: userBeans,
                      icon: Icons.workspace_premium_rounded,
                    ),
                    const SizedBox(height: 30),
                    _sectionTitle("Exclusive Gourmet Add-ons"),
                    const SizedBox(height: 16),
                    _rewardTile(
                      context,
                      dbService,
                      title: "Unlimited Gold Flakes (7 Days)",
                      cost: 300,
                      discount: 120.0,
                      userBeans: userBeans,
                      icon: Icons.star_border_purple500_rounded,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBeanBalanceHeader(int beans) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
      ),
      child: Column(
        children: [
          const Text("TOTAL EXECUTIVE BEANS", style: TextStyle(color: AppColors.greyColor, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 2)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.stars_rounded, color: Color(0xFFD4AF37), size: 36),
              const SizedBox(width: 12),
              Text(
                "$beans",
                style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w900, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text("Spend your beans to unlock elite privileges.", style: TextStyle(color: AppColors.greyColor, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _sectionTitle(String t) {
    return Text(t.toUpperCase(), style: const TextStyle(color: AppColors.primaryColor, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.5));
  }

  Widget _rewardTile(
    BuildContext context,
    DatabaseService db, {
    required String title,
    required int cost,
    required double discount,
    required int userBeans,
    required IconData icon,
  }) {
    bool canAfford = userBeans >= cost;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.03)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.backgroundColor, borderRadius: BorderRadius.circular(16)),
            child: Icon(icon, color: AppColors.primaryColor, size: 28),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.stars_rounded, color: Color(0xFFD4AF37), size: 14),
                    const SizedBox(width: 4),
                    Text("$cost Beans", style: TextStyle(color: canAfford ? Colors.greenAccent : Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: canAfford ? () async {
              if (context.read<SettingsProvider>().hapticsEnabled) HapticFeedback.heavyImpact();
              final success = await db.buyVoucherWithBeans(title, discount, cost);
              if (success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Success! '$title' is now in your vault. 🎟️"), backgroundColor: Colors.green),
                );
              }
            } : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              disabledBackgroundColor: Colors.white10,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            child: Text(canAfford ? "REDEEM" : "LOCKED", style: TextStyle(color: canAfford ? Colors.white : Colors.white24, fontWeight: FontWeight.bold, fontSize: 11)),
          ),
        ],
      ),
    );
  }
}
