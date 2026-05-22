import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../providers/cart_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/app_colors.dart';
import '../services/database_service.dart';
import 'order_tracking_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final TextEditingController _couponController = TextEditingController();
  final DatabaseService _dbService = DatabaseService();
  double _discount = 0.0;
  String _appliedCoupon = "";
  bool _isPlacingOrder = false;
  String _paymentMethod = "Cash on Delivery"; 

  void _triggerHaptic(BuildContext context) {
    if (context.read<SettingsProvider>().hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _applyCoupon() async {
    _triggerHaptic(context);
    final code = _couponController.text.trim().toUpperCase();
    if (code.isEmpty) return;

    // Check global coupons first
    double disc = 0.0;
    if (code == "WELCOME50") {
      disc = 50.0;
    } else if (code == "DELIGHT100") {
      disc = 100.0;
    } else if (code == "ELITE150") {
      disc = 150.0;
    }

    if (disc > 0.0) {
      setState(() {
        _discount = disc;
        _appliedCoupon = code;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Executive Voucher '$code' Applied! ✨"), backgroundColor: Colors.green),
        );
      }
      return;
    }

    // Otherwise look up database vouchers with safety timeout
    try {
      final vouchers = await _dbService.getVouchers().first.timeout(
        const Duration(seconds: 2),
        onTimeout: () => <Map<String, dynamic>>[],
      );
      final index = vouchers.indexWhere((v) => v['code'] == code);

      if (index != -1) {
        setState(() {
          _discount = (vouchers[index]['discount'] ?? 0.0).toDouble();
          _appliedCoupon = code;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Executive Voucher '$code' Applied! ✨"), backgroundColor: Colors.green),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Invalid or Expired Voucher Code."), backgroundColor: Colors.redAccent),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Invalid or Expired Voucher Code."), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _handleCheckout(CartProvider cart, double total, int beans) async {
    if (context.read<SettingsProvider>().hapticsEnabled) HapticFeedback.heavyImpact();

    if (_paymentMethod == "Talha Pay") {
      final success = await _dbService.payWithWallet(total);
      if (!mounted) return;
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Insufficient Executive Balance. Please Refill in Lounge."), backgroundColor: Colors.redAccent),
        );
        return;
      }
    }

    setState(() => _isPlacingOrder = true);

    try {
      final List<Map<String, dynamic>> itemsList = cart.items.values.map((item) => <String, dynamic>{
        'name': item.coffee.name,
        'size': item.size,
        'quantity': item.quantity,
        'price': item.customUnitPrice,
        'imageUrl': item.coffee.imageUrl,
      }).toList();

      final orderData = {
        'items': itemsList,
        'total': total,
        'beansEarned': beans,
        'status': 'Confirmed',
        'paymentMethod': _paymentMethod,
        'couponUsed': _appliedCoupon,
      };

      await _dbService.placeOrder(orderData);

      if (_appliedCoupon.isNotEmpty) {
        // Mark voucher as used in real app logic (DatabaseService already has a placeholder for this)
      }

      if (mounted) {
        final trackedItems = cart.items.values.toList();
        cart.clearCart();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OrderTrackingScreen(
              totalAmount: total,
              beansEarned: beans,
              coffeeItems: trackedItems,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Transmission Error. Check connection.")),
        );
      }
    } finally {
      setState(() => _isPlacingOrder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);
    final double subtotal = cart.totalAmount;
    final double delivery = subtotal > 1500 ? 0 : (subtotal > 0 ? 120 : 0);
    final double tax = subtotal * 0.15; 
    final double finalTotal = (subtotal + delivery + tax - _discount).clamp(0.0, double.infinity);
    final int beansEarned = (subtotal / 25).toInt();

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        title: const Text('Executive Bag', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: 1)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: cart.items.isEmpty
          ? _buildEmptyState()
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      ...cart.items.entries.map((entry) => _buildCartItem(entry.key, entry.value, cart)),
                      const SizedBox(height: 30),
                      _buildPaymentMethodSelector(),
                      const SizedBox(height: 30),
                      _buildAvailableVouchers(),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
                _buildSummaryPanel(subtotal, delivery, tax, finalTotal, beansEarned, cart),
              ],
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_bag_outlined, size: 100, color: AppColors.greyColor.withValues(alpha: 0.1)),
          const SizedBox(height: 24),
          const Text("Your bag is looking light.", style: TextStyle(color: AppColors.greyColor, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryColor),
            child: const Text("Explore Blends", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  Widget _buildCartItem(String key, CartItem item, CartProvider cart) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.03)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: CachedNetworkImage(
              imageUrl: item.coffee.imageUrl,
              width: 85, height: 85, fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.coffee.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Colors.white)),
                Text("Size: ${item.size}", style: const TextStyle(color: AppColors.greyColor, fontSize: 12)),
                const SizedBox(height: 10),
                Text("Rs. ${item.customUnitPrice.toStringAsFixed(0)}", style: const TextStyle(color: AppColors.primaryColor, fontWeight: FontWeight.w900, fontSize: 15)),
              ],
            ),
          ),
          _quantityControl(key, item.quantity, cart),
        ],
      ),
    );
  }

  Widget _quantityControl(String key, int qty, CartProvider cart) {
    return Column(
      children: [
        _miniBtn(Icons.add, () {
          _triggerHaptic(context);
          cart.incrementQuantity(key);
        }),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text("$qty", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        ),
        _miniBtn(Icons.remove, () {
          _triggerHaptic(context);
          cart.decrementQuantity(key);
        }),
      ],
    );
  }

  Widget _miniBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: AppColors.backgroundColor, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, size: 14, color: Colors.white),
      ),
    );
  }

  Widget _buildPaymentMethodSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Executive Payment", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1)),
        const SizedBox(height: 16),
        _paymentTile("Talha Pay (Priority)", Icons.account_balance_wallet_rounded, sub: "Fast & Secure Digital Checkout"),
        const SizedBox(height: 12),
        _paymentTile("Cash on Delivery", Icons.handshake_rounded, sub: "Pay when you receive your brew"),
      ],
    );
  }

  Widget _paymentTile(String title, IconData icon, {String? sub}) {
    bool isSelected = _paymentMethod == title;
    return GestureDetector(
      onTap: () {
        _triggerHaptic(context);
        setState(() => _paymentMethod = title);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryColor.withValues(alpha: 0.08) : AppColors.surfaceColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: isSelected ? AppColors.primaryColor : Colors.white.withValues(alpha: 0.05), width: 1.5),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? AppColors.primaryColor : AppColors.greyColor, size: 24),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: isSelected ? Colors.white : Colors.white70)),
                  if (sub != null) Text(sub, style: const TextStyle(color: AppColors.greyColor, fontSize: 11)),
                ],
              ),
            ),
            if (isSelected) const Icon(Icons.verified_rounded, color: AppColors.primaryColor, size: 22),
          ],
        ),
      ),
    );
  }

  Widget _buildAvailableVouchers() {
    final globalVouchers = [
      {'code': 'WELCOME50', 'title': 'Welcome Discount', 'discount': 50.0},
      {'code': 'DELIGHT100', 'title': 'Delight Special', 'discount': 100.0},
      {'code': 'ELITE150', 'title': 'Elite Exclusive', 'discount': 150.0},
    ];

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _dbService.getVouchers(),
      builder: (context, snapshot) {
        final dbVouchers = snapshot.data ?? [];
        final allVouchers = [...dbVouchers];

        // Add global vouchers if not already present in database vouchers
        for (var gv in globalVouchers) {
          if (!allVouchers.any((v) => v['code'] == gv['code'])) {
            allVouchers.add({
              'code': gv['code'],
              'title': gv['title'],
              'discount': gv['discount'],
              'isUsed': false,
            });
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Available Luxury Vouchers", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 1, color: AppColors.primaryColor)),
            const SizedBox(height: 12),
            ...allVouchers.map((v) => GestureDetector(
              onTap: () {
                _couponController.text = v['code'] ?? '';
                _applyCoupon();
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(color: AppColors.surfaceColor, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white10)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("${v['title']} (${v['code']})", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    Text("-Rs. ${(v['discount'] ?? 0.0).toStringAsFixed(0)}", style: const TextStyle(color: AppColors.primaryColor, fontWeight: FontWeight.bold, fontSize: 12)),
                  ],
                ),
              ),
            )),
          ],
        );
      },
    );
  }

  Widget _buildSummaryPanel(double sub, double del, double tx, double total, int beans, CartProvider cart) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 34),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(40), topRight: Radius.circular(40)),
        boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 20, offset: const Offset(0, -10))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _couponInputField(),
          const SizedBox(height: 25),
          _priceLine("Subtotal", sub),
          _priceLine("Logistics", del),
          _priceLine("Service VAT (15%)", tx),
          if (_discount > 0) _priceLine("Elite Discount", -_discount, isG: true),
          const Divider(color: Colors.white10, height: 40),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Investment", style: TextStyle(color: AppColors.greyColor, fontSize: 12, fontWeight: FontWeight.bold)),
                  Text("Rs. ${total.toStringAsFixed(0)}", style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white)),
                ],
              ),
              SizedBox(
                height: 60, width: 170,
                child: ElevatedButton(
                  onPressed: _isPlacingOrder ? null : () => _handleCheckout(cart, total, beans),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    elevation: 10, shadowColor: AppColors.primaryColor.withValues(alpha: 0.4),
                  ),
                  child: _isPlacingOrder 
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                    : const Text("ORDER NOW", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text("Account will be credited with +$beans Executive Beans", style: const TextStyle(color: AppColors.primaryColor, fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _couponInputField() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _couponController,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            decoration: InputDecoration(
              hintText: "Enter Voucher Code",
              hintStyle: const TextStyle(color: AppColors.greyColor, fontSize: 13),
              filled: true, fillColor: AppColors.backgroundColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              prefixIcon: const Icon(Icons.local_offer_rounded, size: 20, color: AppColors.primaryColor),
            ),
          ),
        ),
        const SizedBox(width: 12),
        ElevatedButton(
          onPressed: _applyCoupon,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: const Text("Apply", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget _priceLine(String l, double v, {bool isG = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(l, style: const TextStyle(color: AppColors.greyColor, fontSize: 14, fontWeight: FontWeight.w500)),
          Text(
            "${v < 0 ? '-' : ''}Rs. ${v.abs().toStringAsFixed(0)}", 
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isG ? Colors.greenAccent : Colors.white70),
          ),
        ],
      ),
    );
  }
}
