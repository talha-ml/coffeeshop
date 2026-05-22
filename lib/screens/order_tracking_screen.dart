import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import '../providers/cart_provider.dart';
import '../utils/app_colors.dart';

class OrderTrackingScreen extends StatefulWidget {
  final double totalAmount;
  final int beansEarned;
  final List<CartItem> coffeeItems;

  const OrderTrackingScreen({
    super.key,
    required this.totalAmount,
    required this.beansEarned,
    required this.coffeeItems,
  });

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  int _currentStep = 0;
  Timer? _timer;
  final List<Map<String, String>> _chatHistory = [];

  final List<Map<String, dynamic>> _steps = [
    {
      'title': 'Order Received',
      'description': 'Your premium selection is being processed.',
      'lottie': 'https://assets10.lottiefiles.com/packages/lf20_m648atcl.json',
    },
    {
      'title': 'Brewing in Progress',
      'description': 'Our master barista is crafting your beverage.',
      'lottie': 'https://assets9.lottiefiles.com/packages/lf20_9n6mrv.json',
    },
    {
      'title': 'Quality Check',
      'description': 'Ensuring your drink meets our 5-star standards.',
      'lottie': 'https://assets5.lottiefiles.com/packages/lf20_s2lryxtd.json',
    },
    {
      'title': 'Out for Delivery',
      'description': 'Your hot brew is on its way to your location.',
      'lottie': 'https://assets1.lottiefiles.com/packages/lf20_jmejebmv.json',
    },
  ];

  @override
  void initState() {
    super.initState();
    
    // Initialize welcome system and barista chats
    _chatHistory.addAll([
      {
        'sender': 'system',
        'text': 'Secure barista hotline connected.',
        'time': _formatTime(DateTime.now()),
      },
      {
        'sender': 'barista',
        'text': 'Hi Talha! I\'ve just received your premium order. I will make sure your cup is crafted to absolute perfection! ☕',
        'time': _formatTime(DateTime.now()),
      }
    ]);

    _timer = Timer.periodic(const Duration(seconds: 6), (timer) {
      if (_currentStep < _steps.length - 1) {
        setState(() {
          _currentStep++;
          _addAutomaticStepMessage(_currentStep);
        });
      } else {
        _timer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatTime(DateTime dt) {
    final hours = dt.hour.toString().padLeft(2, '0');
    final minutes = dt.minute.toString().padLeft(2, '0');
    return '$hours:$minutes';
  }

  void _addAutomaticStepMessage(int step) {
    String msg = '';
    String sender = 'barista';
    if (step == 1) {
      msg = "Tamping the grounds to perfection. The brewing aroma is absolutely divine! ☕🔥";
    } else if (step == 2) {
      msg = "Brewing completed! I'm performing a quick temperature and crema thickness quality check. ✨";
    } else if (step == 3) {
      msg = "Picked up! I've got your hot cup in my thermal bag. Heading your way! 🏍️";
      sender = 'rider';
    }

    if (msg.isNotEmpty) {
      _chatHistory.add({
        'sender': sender,
        'text': msg,
        'time': _formatTime(DateTime.now()),
      });
    }
  }

  void _openChatSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _ChatSheetContent(
          chatHistory: _chatHistory,
          currentStep: _currentStep,
          onMessageSent: () {
            setState(() {}); // Rebuild parent panel teaser
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        title: const Text('Live Track', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          children: [
            _buildAnimatedStatus(),
            const SizedBox(height: 24),
            LiveRouteMap(currentStep: _currentStep),
            const SizedBox(height: 30),
            _buildTimeline(),
            const SizedBox(height: 30),
            BaristaLiveAssistancePanel(
              currentStep: _currentStep,
              chatHistory: _chatHistory,
              onTapChat: () => _openChatSheet(context),
            ),
            const SizedBox(height: 24),
            _buildRewardsBanner(),
            const SizedBox(height: 24),
            _buildOrderReceipt(),
            const SizedBox(height: 40),
            _buildActionButtons(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedStatus() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: Lottie.network(
              _steps[_currentStep]['lottie'],
              errorBuilder: (context, error, stackTrace) => const Icon(Icons.coffee_maker_rounded, size: 80, color: AppColors.primaryColor),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _steps[_currentStep]['title'],
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            _steps[_currentStep]['description'],
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.greyColor, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeline() {
    return Column(
      children: List.generate(_steps.length, (index) {
        final isDone = index <= _currentStep;
        final isCurrent = index == _currentStep;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                isCurrent
                    ? RadarPulseTimelineIndicator(
                        color: AppColors.primaryColor,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 500),
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: AppColors.primaryColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.check, size: 14, color: Colors.white),
                        ),
                      )
                    : AnimatedContainer(
                        duration: const Duration(milliseconds: 500),
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: isDone ? AppColors.primaryColor : Colors.white10,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.transparent, width: 2),
                        ),
                        child: isDone ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
                      ),
                if (index < _steps.length - 1)
                  Container(
                    width: 2,
                    height: 40,
                    color: isDone ? AppColors.primaryColor : Colors.white10,
                  ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Opacity(
                opacity: isDone ? 1.0 : 0.4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_steps[index]['title'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white)),
                    const SizedBox(height: 4),
                    Text(_steps[index]['description'], style: const TextStyle(color: AppColors.greyColor, fontSize: 12)),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildRewardsBanner() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [AppColors.primaryColor, AppColors.primaryColor.withValues(alpha: 0.6)]),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AppColors.primaryColor.withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 8))],
      ),
      child: Row(
        children: [
          const Icon(Icons.stars_rounded, color: Colors.white, size: 36),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Elite Reward Credit", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                Text("Successfully earned +${widget.beansEarned} Executive Beans.", style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderReceipt() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.03)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Digital Summary", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1, color: Colors.white)),
          const Divider(color: Colors.white10, height: 30),
          ...widget.coffeeItems.map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text("${item.coffee.name} (x${item.quantity})", style: const TextStyle(color: Colors.white70, fontSize: 14))),
                Text("Rs. ${(item.customUnitPrice * item.quantity).toStringAsFixed(0)}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              ],
            ),
          )),
          const Divider(color: Colors.white10, height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Grand Total", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.white)),
              Text("Rs. ${widget.totalAmount.toStringAsFixed(0)}", style: const TextStyle(color: AppColors.primaryColor, fontWeight: FontWeight.w900, fontSize: 20)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 60,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 8,
                shadowColor: AppColors.primaryColor.withValues(alpha: 0.4),
              ),
              child: const Text("Return Home", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
            ),
          ),
        ),
      ],
    );
  }
}

// ==========================================
// 1. Live Route Simulation Map & Painters
// ==========================================

class LiveRouteMap extends StatefulWidget {
  final int currentStep;
  const LiveRouteMap({super.key, required this.currentStep});

  @override
  State<LiveRouteMap> createState() => _LiveRouteMapState();
}

class _LiveRouteMapState extends State<LiveRouteMap> with SingleTickerProviderStateMixin {
  late AnimationController _riderController;
  late Animation<double> _riderAnimation;

  @override
  void initState() {
    super.initState();
    _riderController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );

    _riderAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _riderController, curve: Curves.easeInOutCubic),
    );

    if (widget.currentStep == 3) {
      _riderController.forward();
    }
  }

  @override
  void didUpdateWidget(covariant LiveRouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentStep == 3 && oldWidget.currentStep != 3) {
      _riderController.forward(from: 0.0);
    } else if (widget.currentStep < 3 && oldWidget.currentStep == 3) {
      _riderController.reset();
    }
  }

  @override
  void dispose() {
    _riderController.dispose();
    super.dispose();
  }

  Path _createRoutePath(Size size) {
    final path = Path();
    final start = Offset(size.width * 0.15, size.height * 0.5);
    final end = Offset(size.width * 0.85, size.height * 0.5);

    // Smooth Bezier path that curves organically
    final control1 = Offset(size.width * 0.45, size.height * 0.25);
    final control2 = Offset(size.width * 0.55, size.height * 0.75);
    path.moveTo(start.dx, start.dy);
    path.cubicTo(control1.dx, control1.dy, control2.dx, control2.dy, end.dx, end.dy);
    return path;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 200,
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final size = Size(constraints.maxWidth, constraints.maxHeight);
                final path = _createRoutePath(size);

                return AnimatedBuilder(
                  animation: _riderAnimation,
                  builder: (context, child) {
                    final t = _riderAnimation.value;

                    Offset riderPos = Offset(size.width * 0.15, size.height * 0.5);
                    double riderAngle = 0.0;

                    if (path.computeMetrics().isNotEmpty) {
                      final metric = path.computeMetrics().first;
                      final tangent = metric.getTangentForOffset(metric.length * t);
                      if (tangent != null) {
                        riderPos = tangent.position;
                        riderAngle = tangent.angle;
                      }
                    }

                    return Stack(
                      children: [
                        CustomPaint(
                          size: size,
                          painter: MapPainter(
                            currentStep: widget.currentStep,
                            progress: t,
                            path: path,
                          ),
                        ),
                        // Saffron Kitchen HQ Pin
                        Positioned(
                          left: size.width * 0.15 - 16,
                          top: size.height * 0.5 - 28,
                          child: _buildLocationPin(
                            icon: Icons.storefront_rounded,
                            label: 'Saffron HQ',
                            isPulsing: widget.currentStep < 3,
                          ),
                        ),
                        // Residence Pin
                        Positioned(
                          left: size.width * 0.85 - 16,
                          top: size.height * 0.5 - 28,
                          child: _buildLocationPin(
                            icon: Icons.home_rounded,
                            label: 'Your Home',
                            isPulsing: widget.currentStep == 3 && t >= 0.95,
                          ),
                        ),
                        // Moving Rider
                        if (widget.currentStep == 3 || t > 0)
                          Positioned(
                            left: riderPos.dx - 20,
                            top: riderPos.dy - 20,
                            child: Transform.rotate(
                              angle: riderAngle,
                              child: _buildRiderIcon(),
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRiderIcon() {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.primaryColor,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withValues(alpha: 0.5),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: const Center(
        child: Icon(
          Icons.delivery_dining_rounded,
          color: Colors.white,
          size: 22,
        ),
      ),
    );
  }

  Widget _buildLocationPin({
    required IconData icon,
    required String label,
    required bool isPulsing,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            if (isPulsing)
              const _PulsingRing(color: AppColors.primaryColor),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.black87,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primaryColor, width: 2),
              ),
              child: Icon(icon, color: AppColors.primaryColor, size: 16),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _PulsingRing extends StatefulWidget {
  final Color color;
  const _PulsingRing({required this.color});

  @override
  State<_PulsingRing> createState() => _PulsingRingState();
}

class _PulsingRingState extends State<_PulsingRing> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _pulseAnimation = Tween<double>(begin: 1.0, end: 2.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Opacity(
          opacity: ((2.2 - _pulseAnimation.value) / 1.2).clamp(0.0, 1.0),
          child: Container(
            width: 32 * _pulseAnimation.value,
            height: 32 * _pulseAnimation.value,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: widget.color, width: 2),
            ),
          ),
        );
      },
    );
  }
}

class MapPainter extends CustomPainter {
  final int currentStep;
  final double progress;
  final Path path;

  MapPainter({
    required this.currentStep,
    required this.progress,
    required this.path,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw Grid Lines
    final gridPaint = Paint()
      ..color = AppColors.primaryColor.withValues(alpha: 0.04)
      ..strokeWidth = 1.0;

    const int gridCount = 8;
    for (int i = 1; i < gridCount; i++) {
      double y = size.height / gridCount * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);

      double x = size.width / gridCount * i;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    // 2. Draw Compass detail elements
    final compassPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.015)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.5), 60, compassPaint);
    canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.5), 30, compassPaint);

    // 3. Draw dashed backdrop route path
    final pathBackgroundPaint = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    _drawDashedPath(canvas, path, pathBackgroundPaint, 6.0, 4.0);

    // 4. Draw completed route segment in solid gold gradient
    if (progress > 0) {
      final pathProgressPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            AppColors.primaryColor,
            AppColors.primaryColor.withValues(alpha: 0.8),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round;

      if (path.computeMetrics().isNotEmpty) {
        final metric = path.computeMetrics().first;
        final segmentPath = metric.extractPath(0.0, metric.length * progress);
        canvas.drawPath(segmentPath, pathProgressPaint);
      }
    }
  }

  void _drawDashedPath(Canvas canvas, Path path, Paint paint, double dashWidth, double dashSpace) {
    if (path.computeMetrics().isEmpty) return;
    final metric = path.computeMetrics().first;
    double distance = 0.0;
    while (distance < metric.length) {
      final segment = metric.extractPath(distance, distance + dashWidth);
      canvas.drawPath(segment, paint);
      distance += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant MapPainter oldDelegate) =>
      oldDelegate.currentStep != currentStep ||
      oldDelegate.progress != progress ||
      oldDelegate.path != path;
}

// ==========================================
// 2. Active Step Radar Pulse Widgets
// ==========================================

class RadarPulseTimelineIndicator extends StatefulWidget {
  final Widget child;
  final Color color;

  const RadarPulseTimelineIndicator({
    super.key,
    required this.child,
    required this.color,
  });

  @override
  State<RadarPulseTimelineIndicator> createState() => _RadarPulseTimelineIndicatorState();
}

class _RadarPulseTimelineIndicatorState extends State<RadarPulseTimelineIndicator>
    with SingleTickerProviderStateMixin {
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
          painter: RadarPulsePainter(
            progress: _controller.value,
            color: widget.color,
          ),
          child: widget.child,
        );
      },
    );
  }
}

class RadarPulsePainter extends CustomPainter {
  final double progress;
  final Color color;

  RadarPulsePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.width / 2;
    final maxRadius = baseRadius * 2.5;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Outer expanding wave 1
    double radius1 = baseRadius + (maxRadius - baseRadius) * progress;
    double opacity1 = (1.0 - progress).clamp(0.0, 1.0);
    paint.color = color.withValues(alpha: opacity1 * 0.45);
    canvas.drawCircle(center, radius1, paint);

    // Inner offset wave 2
    double progress2 = (progress + 0.5) % 1.0;
    double radius2 = baseRadius + (maxRadius - baseRadius) * progress2;
    double opacity2 = (1.0 - progress2).clamp(0.0, 1.0);
    paint.color = color.withValues(alpha: opacity2 * 0.45);
    canvas.drawCircle(center, radius2, paint);
  }

  @override
  bool shouldRepaint(covariant RadarPulsePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

// ==========================================
// 3. Barista Chat Consultation Widgets
// ==========================================

class BaristaLiveAssistancePanel extends StatelessWidget {
  final int currentStep;
  final List<Map<String, String>> chatHistory;
  final VoidCallback onTapChat;

  const BaristaLiveAssistancePanel({
    super.key,
    required this.currentStep,
    required this.chatHistory,
    required this.onTapChat,
  });

  @override
  Widget build(BuildContext context) {
    final isDelivery = currentStep == 3;
    final name = isDelivery ? 'Zain (Premium Rider)' : 'Ali (Master Barista)';
    final initials = isDelivery ? 'ZR' : 'AB';

    final lastMsg = chatHistory.reversed.firstWhere(
      (m) => m['sender'] != 'system',
      orElse: () => {'text': 'Hotline ready...'},
    );
    final messageText = lastMsg['text'] ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
      ),
      child: Row(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primaryColor,
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.surfaceColor, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  messageText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.greyColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: onTapChat,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryColor.withValues(alpha: 0.3)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: AppColors.primaryColor,
                    size: 13,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Chat',
                    style: TextStyle(
                      color: AppColors.primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatSheetContent extends StatefulWidget {
  final List<Map<String, String>> chatHistory;
  final int currentStep;
  final VoidCallback onMessageSent;

  const _ChatSheetContent({
    required this.chatHistory,
    required this.currentStep,
    required this.onMessageSent,
  });

  @override
  State<_ChatSheetContent> createState() => _ChatSheetContentState();
}

class _ChatSheetContentState extends State<_ChatSheetContent> {
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;
  final List<String> _usedQuestions = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  String _formatTime(DateTime dt) {
    final hours = dt.hour.toString().padLeft(2, '0');
    final minutes = dt.minute.toString().padLeft(2, '0');
    return '$hours:$minutes';
  }

  void _handleQuickReply(String question, String reply) {
    if (_isTyping) return;

    HapticFeedback.lightImpact();

    setState(() {
      _usedQuestions.add(question);
      widget.chatHistory.add({
        'sender': 'user',
        'text': question,
        'time': _formatTime(DateTime.now()),
      });
      _isTyping = true;
    });

    widget.onMessageSent();
    _scrollToBottom();

    Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;

      setState(() {
        widget.chatHistory.add({
          'sender': widget.currentStep == 3 ? 'rider' : 'barista',
          'text': reply,
          'time': _formatTime(DateTime.now()),
        });
        _isTyping = false;
      });

      HapticFeedback.mediumImpact();
      widget.onMessageSent();
      _scrollToBottom();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDelivery = widget.currentStep == 3;
    final senderName = isDelivery ? 'Zain (Rider)' : 'Ali (Barista)';

    final Map<String, String> replies = isDelivery
        ? {
            "Leave it at my doorstep? 🚪": "Sure thing, Talha! I'll place it gently on your doorstep and send you a photo as soon as I drop it off. 🚪",
            "What is your current ETA? ⏱️": "Traffic is light! I am navigating the boulevard now and should be at your location in approximately 4 minutes. ⏱️",
            "Call me when you arrive! 📞": "Will do! I'll ring your phone as soon as I pull up to your gate so you can grab it fresh. 📞",
            "Please keep it upright! 🛵": "No worries! It's secured in our custom cup-holder inside the thermal delivery pack. Not a single drop will spill! 🛵"
          }
        : {
            "Make it extra hot? 🌡️": "Absolutely, Talha! I'm foaming the milk to exactly 70°C. This ensures a rich, warm temperature while keeping the sweet microfoam intact. 🌡️",
            "Add premium saffron? ✨": "Excellent choice! I've added a few premium strands of saffron directly to the brew. It adds a wonderful royal aroma! 👑",
            "What coffee beans are these? 🫘": "This is our signature Medium-Dark roast of single-origin Sidamo Arabica beans, known for its chocolate notes and low acidity! 🫘",
            "Please double-seal the lid! 📦": "Absolutely! I am sealing the lid with food-safe tape and placing it in our insulated premium bag so it remains piping hot and spill-free! 📦"
          };

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: AppColors.backgroundColor,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(32),
          topRight: Radius.circular(32),
        ),
        border: Border(
          top: BorderSide(color: Colors.white12, width: 1.5),
        ),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primaryColor.withValues(alpha: 0.1),
                  radius: 20,
                  child: Icon(
                    isDelivery ? Icons.delivery_dining_rounded : Icons.coffee_rounded,
                    color: AppColors.primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        senderName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'Active Consultation',
                            style: TextStyle(color: Colors.green, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white54),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white10, height: 1),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(24),
              itemCount: widget.chatHistory.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == widget.chatHistory.length) {
                  return _buildTypingBubble(senderName);
                }

                final msg = widget.chatHistory[index];
                final sender = msg['sender'];
                final text = msg['text'] ?? '';
                final time = msg['time'] ?? '';

                if (sender == 'system') {
                  return Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        text,
                        style: const TextStyle(
                          color: AppColors.greyColor,
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  );
                }

                final isUser = sender == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    decoration: BoxDecoration(
                      color: isUser ? AppColors.primaryColor : const Color(0xFF1B1E26),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(isUser ? 16 : 4),
                        topRight: Radius.circular(isUser ? 4 : 16),
                        bottomLeft: const Radius.circular(16),
                        bottomRight: const Radius.circular(16),
                      ),
                      border: isUser
                          ? null
                          : Border.all(
                              color: AppColors.primaryColor.withValues(alpha: 0.15),
                            ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!isUser)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              sender == 'rider' ? 'Zain (Rider)' : 'Ali (Barista)',
                              style: const TextStyle(
                                color: AppColors.primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        Text(
                          text,
                          style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.3),
                        ),
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.bottomRight,
                          child: Text(
                            time,
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(color: Colors.white10, height: 1),
          Container(
            padding: const EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 24),
            color: AppColors.surfaceColor,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Select a quick question to ask:',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    children: replies.entries.map((entry) {
                      final question = entry.key;
                      final reply = entry.value;
                      final isUsed = _usedQuestions.contains(question);

                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ActionChip(
                          onPressed: isUsed || _isTyping
                              ? null
                              : () => _handleQuickReply(question, reply),
                          backgroundColor: isUsed
                              ? Colors.white.withValues(alpha: 0.03)
                              : AppColors.secondaryColor,
                          disabledColor: Colors.white.withValues(alpha: 0.03),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: isUsed
                                  ? Colors.transparent
                                  : AppColors.primaryColor.withValues(alpha: 0.3),
                            ),
                          ),
                          label: Text(
                            question,
                            style: TextStyle(
                              color: isUsed ? Colors.white30 : Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingBubble(String senderName) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1B1E26),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
          border: Border.all(
            color: AppColors.primaryColor.withValues(alpha: 0.15),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              senderName,
              style: const TextStyle(
                color: AppColors.primaryColor,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 6),
            const TypingIndicator(),
          ],
        ),
      ),
    );
  }
}

class TypingIndicator extends StatefulWidget {
  const TypingIndicator({super.key});

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final delay = index * 0.2;
            final progress = (_controller.value - delay) % 1.0;
            final opacity = (progress < 0.5)
                ? (progress * 2.0).clamp(0.2, 1.0)
                : (1.0 - (progress - 0.5) * 2.0).clamp(0.2, 1.0);

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: AppColors.primaryColor.withValues(alpha: opacity),
                shape: BoxShape.circle,
              ),
            );
          },
        );
      }),
    );
  }
}
