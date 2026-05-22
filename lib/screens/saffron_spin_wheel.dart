import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';
import '../services/database_service.dart';
import '../providers/settings_provider.dart';

class SaffronSpinWheelScreen extends StatefulWidget {
  const SaffronSpinWheelScreen({super.key});

  @override
  State<SaffronSpinWheelScreen> createState() => _SaffronSpinWheelScreenState();
}

class _SaffronSpinWheelScreenState extends State<SaffronSpinWheelScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  final DatabaseService _dbService = DatabaseService();
  
  double _startRotation = 0.0;
  double _endRotation = 0.0;
  bool _isSpinning = false;
  String? _wonPrize;

  Timer? _cooldownTimer;
  Duration? _timeRemaining;
  bool _isOnCooldown = false;
  static const String _prefKey = 'last_spin_time';

  final List<Map<String, dynamic>> _prizes = [
    {"label": "Rs. 100 Voucher 🎟️", "code": "SPIN100", "discount": 100.0, "color": const Color(0xFFCE9E47)},
    {"label": "Free Cardamom 🌿", "code": "FREE_CARD", "discount": 40.0, "color": const Color(0xFFB48A37)},
    {"label": "25 Bonus Beans 🌟", "code": "BEANS25", "beans": 25, "color": const Color(0xFFEBCB86)},
    {"label": "Rs. 150 Voucher ✨", "code": "SPIN150", "discount": 150.0, "color": const Color(0xFFCE9E47)},
    {"label": "Free Saffron Topping 🌸", "code": "FREE_SAFF", "discount": 120.0, "color": const Color(0xFFB48A37)},
    {"label": "50 Bonus Beans 🥇", "code": "BEANS50", "beans": 50, "color": const Color(0xFFEBCB86)},
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.decelerate,
    );

    _controller.addListener(() => setState(() {}));

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _onSpinComplete();
      }
    });

    _checkCooldown();
  }

  @override
  void dispose() {
    _controller.dispose();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _spinWheel() {
    if (_isSpinning || _isOnCooldown) return;
    if (context.read<SettingsProvider>().hapticsEnabled) HapticFeedback.mediumImpact();

    setState(() {
      _isSpinning = true;
      _wonPrize = null;
    });

    final random = Random();
    final double extraRotations = (5 + random.nextInt(5)) * 2 * pi;
    final double targetOffset = random.nextDouble() * 2 * pi;
    
    _startRotation = _endRotation % (2 * pi);
    _endRotation = _startRotation + extraRotations + targetOffset;

    _controller.reset();
    _controller.forward();
  }

  Future<void> _onSpinComplete() async {
    final double finalAngle = _endRotation % (2 * pi);
    double needleAngle = (1.5 * pi - finalAngle) % (2 * pi);
    if (needleAngle < 0) needleAngle += 2 * pi;

    final int sliceCount = _prizes.length;
    final double sliceAngle = 2 * pi / sliceCount;
    
    int winningIndex = (needleAngle / sliceAngle).floor() % sliceCount;
    final prize = _prizes[winningIndex];

    setState(() {
      _isSpinning = false;
      _wonPrize = prize["label"];
    });

    // Save cooldown locally
    final now = DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, now.toIso8601String());
    setState(() {
      _isOnCooldown = true;
      _timeRemaining = const Duration(hours: 24);
    });
    _startCooldownTimer(now.add(const Duration(hours: 24)));

    // Save to Cloud
    try {
      if (prize.containsKey("beans")) {
        await _dbService.updateLoyaltyBeans(prize["beans"]);
      }
      if (prize.containsKey("discount")) {
        final uniqueCode = "${prize['code']}-${Random().nextInt(999)}";
        await _dbService.issueVoucher(uniqueCode, prize["label"], prize["discount"]);
      }
    } catch (e) {
      debugPrint("Cloud sync error: $e");
    }

    if (mounted) {
      if (context.read<SettingsProvider>().hapticsEnabled) HapticFeedback.heavyImpact();
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.surfaceColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          title: const Center(
            child: Column(
              children: [
                Icon(Icons.workspace_premium, color: AppColors.primaryColor, size: 54),
                SizedBox(height: 12),
                Text("Magnificent Win! 🎉", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 20)),
              ],
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            height: 180,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Positioned.fill(child: CelebrationBurst()),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("You have secured the following reward:", style: TextStyle(color: AppColors.greyColor, fontSize: 14), textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    Text(prize["label"], style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.primaryColor, fontSize: 18), textAlign: TextAlign.center),
                    const SizedBox(height: 18),
                    const Text("This reward has been synced to your Executive Account.", style: TextStyle(color: AppColors.greyColor, fontSize: 11), textAlign: TextAlign.center),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            Center(
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryColor, 
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                ),
                child: const Text("Thank You!", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _checkCooldown() async {
    final prefs = await SharedPreferences.getInstance();
    final lastSpinStr = prefs.getString(_prefKey);
    if (lastSpinStr != null) {
      final lastSpinTime = DateTime.parse(lastSpinStr);
      final nextSpinTime = lastSpinTime.add(const Duration(hours: 24));
      final now = DateTime.now();
      if (now.isBefore(nextSpinTime)) {
        setState(() {
          _isOnCooldown = true;
          _timeRemaining = nextSpinTime.difference(now);
        });
        _startCooldownTimer(nextSpinTime);
      }
    }
  }

  void _startCooldownTimer(DateTime nextSpinTime) {
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final now = DateTime.now();
      if (now.isAfter(nextSpinTime)) {
        timer.cancel();
        setState(() {
          _isOnCooldown = false;
          _timeRemaining = null;
        });
      } else {
        setState(() {
          _timeRemaining = nextSpinTime.difference(now);
        });
      }
    });
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final String hours = twoDigits(duration.inHours);
    final String minutes = twoDigits(duration.inMinutes.remainder(60));
    final String seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    final double currentRotation = _startRotation + (_endRotation - _startRotation) * _animation.value;

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        title: const Text("Saffron Wheel", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceColor, 
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.03)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.stars_rounded, color: AppColors.primaryColor, size: 32),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          "Spin the executive wheel to unlock gourmet discounts or bonus platinum beans.",
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13, height: 1.4),
                        ),
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 60),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 300,
                      height: 300,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle, 
                        boxShadow: [BoxShadow(color: AppColors.primaryColor.withValues(alpha: 0.15), blurRadius: 40, spreadRadius: 10)], 
                        border: Border.all(color: const Color(0xFFCE9E47), width: 8),
                      ),
                    ),
                    Transform.rotate(
                      angle: currentRotation,
                      child: SizedBox(width: 280, height: 280, child: CustomPaint(painter: WheelPainter(prizes: _prizes))),
                    ),
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: AppColors.backgroundColor, 
                        shape: BoxShape.circle, 
                        border: Border.all(color: const Color(0xFFCE9E47), width: 4),
                        boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 10)],
                      ),
                      child: const Center(child: Icon(Icons.star_rounded, color: Color(0xFFCE9E47), size: 24)),
                    ),
                    Positioned(top: -5, child: SizedBox(width: 25, height: 40, child: CustomPaint(painter: NeedlePainter()))),
                  ],
                ),
                const SizedBox(height: 60),
                SizedBox(
                  width: double.infinity,
                  height: 64,
                  child: ElevatedButton(
                    onPressed: (_isSpinning || _isOnCooldown) ? null : _spinWheel,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isOnCooldown ? AppColors.surfaceColor : AppColors.primaryColor, 
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      elevation: _isOnCooldown ? 0 : 10,
                      shadowColor: _isOnCooldown ? Colors.transparent : AppColors.primaryColor.withValues(alpha: 0.4),
                      side: _isOnCooldown ? BorderSide(color: Colors.white.withValues(alpha: 0.05)) : null,
                    ),
                    child: _isSpinning
                        ? const CircularProgressIndicator(color: Colors.white)
                        : _isOnCooldown
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.timer_outlined, color: AppColors.greyColor, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    "NEXT SPIN IN ${_formatDuration(_timeRemaining ?? Duration.zero)}",
                                    style: const TextStyle(color: AppColors.greyColor, fontSize: 15, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              )
                            : const Text("SPIN FOR REWARDS", style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                  ),
                ),
                if (_wonPrize != null) 
                  Padding(
                    padding: const EdgeInsets.only(top: 24), 
                    child: Text("Recently Claimed: $_wonPrize", style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WheelPainter extends CustomPainter {
  final List<Map<String, dynamic>> prizes;
  WheelPainter({required this.prizes});

  @override
  void paint(Canvas canvas, Size size) {
    final double radius = size.width / 2;
    final Offset center = Offset(radius, radius);
    final int count = prizes.length;
    final double sweepAngle = 2 * pi / count;

    for (int i = 0; i < count; i++) {
      final double startAngle = i * sweepAngle;
      final paint = Paint()..color = prizes[i]["color"] as Color..style = PaintingStyle.fill;
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius), startAngle, sweepAngle, true, paint);

      canvas.save();
      final double textAngle = startAngle + sweepAngle / 2;
      canvas.translate(center.dx, center.dy);
      canvas.rotate(textAngle);
      final textSpan = TextSpan(
        text: prizes[i]["label"].toString().replaceFirst(" ", "\n"), 
        style: const TextStyle(color: Color(0xFF4A3204), fontSize: 10, fontWeight: FontWeight.w900),
      );
      final textPainter = TextPainter(text: textSpan, textDirection: TextDirection.ltr, textAlign: TextAlign.center);
      textPainter.layout();
      textPainter.paint(canvas, Offset(radius * 0.45, -textPainter.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class NeedlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.redAccent..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(0, 0)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
    
    final dotPaint = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(size.width / 2, 5), 3, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class CelebrationBurst extends StatefulWidget {
  const CelebrationBurst({super.key});

  @override
  State<CelebrationBurst> createState() => _CelebrationBurstState();
}

class _CelebrationBurstState extends State<CelebrationBurst> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<Particle> _particles = [];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..forward();

    final rand = Random();
    for (int i = 0; i < 40; i++) {
      _particles.add(Particle(
        x: rand.nextDouble() * 300 - 150,
        y: rand.nextDouble() * -120 - 40,
        vx: rand.nextDouble() * 5 - 2.5,
        vy: rand.nextDouble() * 6 + 3.5,
        size: rand.nextDouble() * 5 + 3,
        color: rand.nextBool() ? const Color(0xFFCE9E47) : const Color(0xFFEBCB86),
      ));
    }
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
          size: const Size(double.infinity, 300),
          painter: ParticlePainter(_particles, _controller.value),
        );
      },
    );
  }
}

class Particle {
  double x, y, vx, vy, size;
  Color color;
  Particle({required this.x, required this.y, required this.vx, required this.vy, required this.size, required this.color});
}

class ParticlePainter extends CustomPainter {
  final List<Particle> particles;
  final double progress;
  ParticlePainter(this.particles, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final double midX = size.width / 2;
    for (var p in particles) {
      final double x = midX + p.x + p.vx * progress * 80;
      final double y = p.y + p.vy * progress * 200;
      
      final paint = Paint()
        ..color = p.color.withValues(alpha: (1.0 - progress).clamp(0.0, 1.0))
        ..style = PaintingStyle.fill;
        
      canvas.drawCircle(Offset(x, y), p.size, paint);
    }
  }

  @override
  bool shouldRepaint(covariant ParticlePainter oldDelegate) => true;
}
