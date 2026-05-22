import 'dart:ui';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';

import '../services/gemini_service.dart';
import '../utils/app_colors.dart';
import '../models/coffee_model.dart';
import '../services/data_seeder.dart';
import '../services/database_service.dart';
import '../providers/cart_provider.dart';

class AIAssistantScreen extends StatefulWidget {
  const AIAssistantScreen({super.key});

  @override
  State<AIAssistantScreen> createState() => _AIAssistantScreenState();
}

class _AIAssistantScreenState extends State<AIAssistantScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  final GeminiService _geminiService = GeminiService();
  final DatabaseService _dbService = DatabaseService();
  bool _isLoading = false;
  String _userName = "Guest";

  final List<Map<String, String>> _suggestionChips = [
    {
      "label": "Recommendations? ☕",
      "prompt": "Recommend a drink that matches a royal and sophisticated vibe."
    },
    {
      "label": "Explain Kashmiri Tea 🌸",
      "prompt": "What makes the Kashmiri Pink Tea special at Talha's Cafe?"
    },
    {
      "label": "Low Caffeine? 🍃",
      "prompt": "Suggest something light and refreshing with low caffeine."
    },
    {
      "label": "Surprise Me! ✨",
      "prompt": "Surprise me with your most luxurious coffee recommendation."
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadUserAndGreet();
  }

  Future<void> _loadUserAndGreet() async {
    final doc = await _dbService.getUserProfile().first;
    if (doc != null && doc.exists) {
      final data = doc.data() as Map<String, dynamic>?;
      _userName = data?['name'] ?? "Guest";
    }

    setState(() {
      _messages.add({
        "role": "ai",
        "text":
            "Good day, $_userName! Welcome to the Executive Lounge. I am Alex, your Master Barista.\n\nIt would be my pleasure to assist you in selecting a brew that perfectly complements your refined taste today. How may I serve you?",
        "suggestedCoffee": null,
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCirc,
        );
      }
    });
  }

  Coffee? _detectSuggestedCoffee(String text) {
    final textLower = text.toLowerCase();
    for (var coffee in DataSeeder.localCoffees) {
      if (textLower.contains(coffee.name.toLowerCase())) {
        return coffee;
      }
    }
    if (textLower.contains("signature milk tea") || textLower.contains("doodh patti")) {
      return DataSeeder.localCoffees.firstWhere((c) => c.id == "doodh_patti_1");
    } else if (textLower.contains("pink tea") || textLower.contains("kashmiri")) {
      return DataSeeder.localCoffees.firstWhere((c) => c.id == "kashmiri_1");
    } else if (textLower.contains("zafrani") || textLower.contains("saffron")) {
      return DataSeeder.localCoffees.firstWhere((c) => c.id == "zafrani_1");
    }
    return null;
  }

  void _sendMessage(String userMessage) async {
    if (userMessage.trim().isEmpty) return;
    _controller.clear();

    setState(() {
      _messages.add({"role": "user", "text": userMessage, "suggestedCoffee": null});
      _isLoading = true;
    });

    _scrollToBottom();

    final String aiResponse = await _geminiService.getResponse(userMessage);
    final Coffee? suggested = _detectSuggestedCoffee(aiResponse);

    setState(() {
      _messages.add({"role": "ai", "text": aiResponse, "suggestedCoffee": suggested});
      _isLoading = false;
    });

    _scrollToBottom();
  }

  void _resetConversation() {
    _geminiService.resetChat();
    setState(() {
      _messages.clear();
      _messages.add({
        "role": "ai",
        "text": "The slate is clean, $_userName. A fresh coffee journey awaits. What shall we brew first? ☕",
        "suggestedCoffee": null,
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            const Text("Alex • Master Barista", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            Text("PREMIUM SERVICE", style: TextStyle(color: AppColors.primaryColor.withValues(alpha: 0.8), fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded, size: 20, color: AppColors.greyColor),
            onPressed: _resetConversation,
            tooltip: "Reset Session",
          ),
          const SizedBox(width: 10),
        ],
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              physics: const BouncingScrollPhysics(),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final bool isUser = msg["role"] == "user";
                final Coffee? suggested = msg["suggestedCoffee"];

                return Padding(
                  padding: const EdgeInsets.only(bottom: 20.0),
                  child: Column(
                    crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (!isUser) _baristaBadge(),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                              decoration: BoxDecoration(
                                color: isUser ? AppColors.primaryColor : AppColors.surfaceColor,
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(24),
                                  topRight: const Radius.circular(24),
                                  bottomLeft: Radius.circular(isUser ? 24 : 6),
                                  bottomRight: Radius.circular(isUser ? 6 : 24),
                                ),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.03)),
                                boxShadow: [
                                  BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 4)),
                                ],
                              ),
                              child: Text(
                                msg["text"]!,
                                style: TextStyle(
                                  color: isUser ? Colors.white : Colors.white.withValues(alpha: 0.9),
                                  fontSize: 14,
                                  height: 1.5,
                                  fontWeight: isUser ? FontWeight.w500 : FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                          if (isUser) _userBadge(),
                        ],
                      ),
                      if (suggested != null) _suggestedProductAction(suggested),
                    ],
                  ),
                );
              },
            ),
          ),
          if (_isLoading) _loadingIndicator(),
          if (!_isLoading) _suggestionChipsRow(),
          _chatInput(),
        ],
      ),
    );
  }

  Widget _baristaBadge() {
    return Container(
      width: 32,
      height: 32,
      margin: const EdgeInsets.only(right: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.primaryColor, Color(0xFF8B4513)]),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white24, width: 1.5),
      ),
      child: const Center(child: Icon(Icons.auto_awesome, color: Colors.white, size: 16)),
    );
  }

  Widget _userBadge() {
    return Container(
      width: 32,
      height: 32,
      margin: const EdgeInsets.only(left: 10),
      decoration: BoxDecoration(
        color: AppColors.secondaryColor,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white12),
      ),
      child: const Center(child: Icon(Icons.person_rounded, color: AppColors.greyColor, size: 18)),
    );
  }

  Widget _suggestedProductAction(Coffee coffee) {
    return Padding(
      padding: const EdgeInsets.only(left: 42, top: 12, right: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primaryColor.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: CachedNetworkImage(
                    imageUrl: coffee.imageUrl,
                    width: 55,
                    height: 55,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Shimmer.fromColors(
                      baseColor: AppColors.secondaryColor,
                      highlightColor: AppColors.surfaceColor,
                      child: Container(color: Colors.white, width: 55, height: 55),
                    ),
                    errorWidget: (context, url, error) => Container(
                      width: 55,
                      height: 55,
                      color: AppColors.secondaryColor,
                      child: const Icon(Icons.coffee, size: 24, color: AppColors.greyColor),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(coffee.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white)),
                      const SizedBox(height: 2),
                      Text("Rs. ${coffee.price.toStringAsFixed(0)}", style: const TextStyle(color: AppColors.primaryColor, fontSize: 12, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    context.read<CartProvider>().addToCart(coffee);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text("Excellent choice! ${coffee.name} added to your bag."),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: AppColors.primaryColor,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: const Text("Order Now", style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _loadingIndicator() {
    return Container(
      padding: const EdgeInsets.all(20),
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          _baristaBadge(),
          const Text(
            "Alex is crafting a response...",
            style: TextStyle(color: AppColors.greyColor, fontSize: 12, fontStyle: FontStyle.italic),
          ),
          const SizedBox(width: 12),
          const GlowingVoiceWave(),
        ],
      ),
    );
  }

  Widget _suggestionChipsRow() {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _suggestionChips.length,
        itemBuilder: (context, index) {
          final chip = _suggestionChips[index];
          return GestureDetector(
            onTap: () => _sendMessage(chip["prompt"]!),
            child: Container(
              margin: EdgeInsets.only(left: index == 0 ? 20 : 10, right: index == _suggestionChips.length - 1 ? 20 : 0),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: AppColors.surfaceColor,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.primaryColor.withValues(alpha: 0.2)),
              ),
              alignment: Alignment.center,
              child: Text(chip["label"]!, style: const TextStyle(color: AppColors.primaryColor, fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          );
        },
      ),
    );
  }

  Widget _chatInput() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 15, 20, 25),
      decoration: BoxDecoration(
        color: AppColors.backgroundColor,
        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10, offset: const Offset(0, -5))],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              style: const TextStyle(color: Colors.white, fontSize: 15),
              decoration: InputDecoration(
                hintText: "Ask Alex anything...",
                hintStyle: const TextStyle(color: AppColors.greyColor, fontSize: 14),
                filled: true,
                fillColor: AppColors.surfaceColor,
                contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(32), borderSide: BorderSide.none),
              ),
              onSubmitted: _sendMessage,
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => _sendMessage(_controller.text),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.primaryColor,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: AppColors.primaryColor, blurRadius: 10, offset: Offset(0, 4))],
              ),
              child: const Icon(Icons.send_rounded, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

class GlowingVoiceWave extends StatefulWidget {
  const GlowingVoiceWave({super.key});

  @override
  State<GlowingVoiceWave> createState() => _GlowingVoiceWaveState();
}

class _GlowingVoiceWaveState extends State<GlowingVoiceWave> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          size: const Size(60, 20),
          painter: WavePainter(_controller.value),
        );
      },
    );
  }
}

class WavePainter extends CustomPainter {
  final double progress;
  WavePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final double width = size.width;
    final double height = size.height;
    final double midY = height / 2;

    final List<Map<String, dynamic>> waveConfigs = [
      {
        'color': AppColors.primaryColor.withValues(alpha: 0.8),
        'amplitude': 6.0,
        'frequency': 2.0,
        'phase': 0.0,
      },
      {
        'color': const Color(0xFFD17842).withValues(alpha: 0.5),
        'amplitude': 4.0,
        'frequency': 3.5,
        'phase': pi / 2,
      },
      {
        'color': const Color(0xFFEBCB86).withValues(alpha: 0.3),
        'amplitude': 2.0,
        'frequency': 1.5,
        'phase': pi,
      },
    ];

    for (var config in waveConfigs) {
      paint.color = config['color'] as Color;
      final path = Path();
      path.moveTo(0, midY);

      for (double x = 0; x <= width; x += 1) {
        final double normalizedX = x / width;
        final double edgeFade = sin(normalizedX * pi);
        final double currentAmp = (config['amplitude'] as double) * edgeFade;
        final double freq = config['frequency'] as double;
        final double phase = config['phase'] as double;
        
        final double y = midY + sin(normalizedX * freq * 2 * pi - progress * 2 * pi + phase) * currentAmp;
        path.lineTo(x, y);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant WavePainter oldDelegate) => oldDelegate.progress != progress;
}
