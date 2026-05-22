import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';
import '../services/database_service.dart';
import '../providers/settings_provider.dart';
import 'saffron_spin_wheel.dart';
import 'chai_brew_simulator.dart';
import 'settings_screen.dart';
import 'wallet_transactions_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final DatabaseService _dbService = DatabaseService();
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadLocalImage();
  }

  Future<void> _loadLocalImage() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('profile_image_path');
    if (path != null) {
      setState(() => _imageFile = File(path));
    }
  }

  void _triggerHaptic(BuildContext context) {
    if (context.read<SettingsProvider>().hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
  }

  Future<void> _pickImage() async {
    _triggerHaptic(context);
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('profile_image_path', image.path);
      setState(() => _imageFile = File(image.path));
    }
  }

  String _getTier(int beans) {
    if (beans >= 1000) return "PLATINUM";
    if (beans >= 500) return "GOLD";
    return "SILVER";
  }

  Color _getTierColor(String tier) {
    if (tier == "PLATINUM") return const Color(0xFFE5E4E2);
    if (tier == "GOLD") return const Color(0xFFD4AF37);
    return const Color(0xFFC0C0C0);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot?>(
      stream: _dbService.getUserProfile(),
      builder: (context, snapshot) {
        final userData = snapshot.data?.data() as Map<String, dynamic>? ?? {};
        final name = userData['name'] ?? "Executive Member";
        final bio = userData['bio'] ?? "Savoring every sip of perfection.";
        final beans = userData['beans'] ?? 0;
        final walletBalance = (userData['walletBalance'] ?? 0.0).toDouble();
        final tier = _getTier(beans);

        return Scaffold(
          appBar: AppBar(
            title: Text("$tier LOUNGE", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 2, color: _getTierColor(tier))),
            centerTitle: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.settings_outlined, color: AppColors.greyColor),
                onPressed: () {
                  _triggerHaptic(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
                },
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 10),
                _buildAvatarSection(tier),
                const SizedBox(height: 20),
                Text(name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                Text(bio, style: const TextStyle(color: AppColors.greyColor, fontSize: 14, fontStyle: FontStyle.italic)),
                const SizedBox(height: 35),
                
                _buildWalletCard(walletBalance),
                const SizedBox(height: 16),
                _buildLoyaltyCard(beans, tier),
                
                const SizedBox(height: 40),
                _buildSectionHeader("Active Vouchers"),
                const SizedBox(height: 12),
                _buildVouchersList(),
                
                const SizedBox(height: 35),
                _buildSectionHeader("Executive Services"),
                const SizedBox(height: 12),
                _buildQuickActions(),
                
                const SizedBox(height: 35),
                _buildSectionHeader("Activity Feed"),
                const SizedBox(height: 12),
                _buildRecentActivity(),
                
                const SizedBox(height: 50),
                _buildLogoutButton(),
                const SizedBox(height: 60),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAvatarSection(String tier) {
    return Center(
      child: GestureDetector(
        onTap: _pickImage,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [
                  _getTierColor(tier),
                  _getTierColor(tier).withValues(alpha: 0.3),
                ]),
              ),
              child: CircleAvatar(
                radius: 58,
                backgroundColor: AppColors.surfaceColor,
                backgroundImage: _imageFile != null ? FileImage(_imageFile!) : const NetworkImage('https://i.pravatar.cc/150?u=talha') as ImageProvider,
              ),
            ),
            Positioned(
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: _getTierColor(tier),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 10)],
                ),
                child: Text(
                  tier,
                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWalletCard(double balance) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("TALHA PAY BALANCE", style: TextStyle(color: AppColors.greyColor, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                  const SizedBox(height: 6),
                  Text("Rs. ${balance.toStringAsFixed(0)}", style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white)),
                ],
              ),
              GestureDetector(
                onTap: () {
                  _triggerHaptic(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletTransactionsScreen()));
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.primaryColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.history_edu_rounded, color: AppColors.primaryColor, size: 28),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () => _showTopUpDialog(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: const Text("REFILL ACCOUNT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1)),
            ),
          ),
        ],
      ),
    );
  }

  void _showTopUpDialog() {
    final amountController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Refill Wallet", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: amountController,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          decoration: InputDecoration(
            labelText: "Amount (Rs.)",
            labelStyle: const TextStyle(color: AppColors.greyColor),
            prefixText: "Rs. ",
            prefixStyle: const TextStyle(color: AppColors.primaryColor, fontWeight: FontWeight.bold),
            filled: true,
            fillColor: AppColors.backgroundColor,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel", style: TextStyle(color: AppColors.greyColor))),
          ElevatedButton(
            onPressed: () async {
              if (context.read<SettingsProvider>().hapticsEnabled) HapticFeedback.heavyImpact();
              final double? amount = double.tryParse(amountController.text);
              if (amount != null && amount > 0) {
                await _dbService.topUpWallet(amount);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Wallet Refilled! 💎")));
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text("Confirm", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildLoyaltyCard(int beans, String tier) {
    const int target = 200;
    final double progress = (beans % target) / target;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: LinearGradient(
          colors: [
            _getTierColor(tier).withValues(alpha: 0.8),
            _getTierColor(tier).withValues(alpha: 0.4),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [BoxShadow(color: _getTierColor(tier).withValues(alpha: 0.2), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("$tier STATUS", style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 2)),
              const Icon(Icons.stars_rounded, color: Colors.black, size: 26),
            ],
          ),
          const SizedBox(height: 14),
          Text("$beans Beans", style: const TextStyle(color: Colors.black, fontSize: 38, fontWeight: FontWeight.w900)),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LinearProgressIndicator(value: progress, minHeight: 12, backgroundColor: Colors.black12, color: Colors.black),
          ),
          const SizedBox(height: 14),
          Text("Collect ${target - (beans % target)} more beans for a free beverage.", style: const TextStyle(color: Colors.black54, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildVouchersList() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _dbService.getVouchers(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Text("No active vouchers. Play games to win!", style: TextStyle(color: AppColors.greyColor, fontSize: 12));
        }
        return Column(
          children: snapshot.data!.map((v) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primaryColor.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.local_offer_rounded, color: AppColors.primaryColor),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(v['title'] ?? "Voucher", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  Text("Code: ${v['code']}", style: const TextStyle(color: AppColors.greyColor, fontSize: 11)),
                ])),
                Text("-Rs. ${v['discount']}", style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
              ],
            ),
          )).toList(),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Align(
      alignment: Alignment.centerLeft, 
      child: Text(title.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.8, color: AppColors.primaryColor))
    );
  }

  Widget _buildRecentActivity() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _dbService.getOrderHistory(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 40),
            decoration: BoxDecoration(color: AppColors.surfaceColor, borderRadius: BorderRadius.circular(24)),
            child: const Center(child: Text("No coffee explorations yet.", style: TextStyle(color: AppColors.greyColor, fontSize: 13))),
          );
        }
        return Column(
          children: snapshot.data!.take(3).map((order) {
            final timestamp = (order['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.primaryColor.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: const Icon(Icons.coffee_rounded, color: AppColors.primaryColor, size: 20),
              ),
              title: const Text("Signature Order", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white)),
              subtitle: Text("${timestamp.day}/${timestamp.month} • Rs. ${order['total']}", style: const TextStyle(color: AppColors.greyColor, fontSize: 12)),
              trailing: const Icon(Icons.check_circle_rounded, color: Colors.greenAccent, size: 18),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildQuickActions() {
    return Column(
      children: [
        _actionTile("The Saffron Lucky Wheel", "Spin daily to unlock elite discounts.", Icons.auto_awesome_rounded, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SaffronSpinWheelScreen()))),
        const SizedBox(height: 14),
        _actionTile("Virtual Brew Simulator", "Master the art of traditional brewing.", Icons.coffee_maker_rounded, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChaiBrewSimulatorScreen()))),
      ],
    );
  }

  Widget _actionTile(String title, String sub, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        _triggerHaptic(context);
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: AppColors.surfaceColor, borderRadius: BorderRadius.circular(28), border: Border.all(color: Colors.white.withValues(alpha: 0.04))),
        child: Row(children: [
          Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.backgroundColor, borderRadius: BorderRadius.circular(16)), child: Icon(icon, color: AppColors.primaryColor, size: 26)),
          const SizedBox(width: 20),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white)),
            Text(sub, style: const TextStyle(color: AppColors.greyColor, fontSize: 12)),
          ])),
          const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppColors.greyColor),
        ]),
      ),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        onPressed: () async {
          _triggerHaptic(context);
          await FirebaseAuth.instance.signOut();
          if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
        },
        icon: const Icon(Icons.power_settings_new_rounded, color: Colors.redAccent, size: 20),
        label: const Text("Sign Out of Executive Account", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 15)),
        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 18)),
      ),
    );
  }
}
