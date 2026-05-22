import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';
import '../services/database_service.dart';

class ChaiBrewSimulatorScreen extends StatefulWidget {
  const ChaiBrewSimulatorScreen({super.key});

  @override
  State<ChaiBrewSimulatorScreen> createState() => _ChaiBrewSimulatorScreenState();
}

class _ChaiBrewSimulatorScreenState extends State<ChaiBrewSimulatorScreen> with SingleTickerProviderStateMixin {
  int _activeStep = 0; 
  final DatabaseService _dbService = DatabaseService();

  String _selectedVessel = "Clay Pot (Handi) 🏺";
  final List<String> _vessels = ["Clay Pot (Handi) 🏺", "Copper Kettle (Tamba) 🫖", "Royal Silver Pot 🏆"];
  
  String _selectedTea = "Gold Dust Tea 🌿";
  final List<String> _teas = ["Gold Dust Tea 🌿", "Kashmiri Pink Leaves 🌸", "Peshawari Green Leaves 🍃"];
  
  bool _addSaffron = false;
  bool _addCardamom = false;
  bool _addJaggery = false;

  double _flameTemp = 75.0; 
  
  late AnimationController _steamController;
  Timer? _brewTimer;
  double _brewProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _steamController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _steamController.dispose();
    _brewTimer?.cancel();
    super.dispose();
  }

  void _startBrewing() {
    setState(() {
      _activeStep = 3;
      _brewProgress = 0.0;
    });

    _brewTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      setState(() {
        if (_brewProgress < 1.0) {
          _brewProgress += 0.015;
        } else {
          _brewTimer?.cancel();
          _completeBrew();
        }
      });
    });
  }

  Future<void> _completeBrew() async {
    setState(() => _activeStep = 4);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('coupon_TALHABREW_active', true);
      await _dbService.issueVoucher("TALHABREW", "Brew Master Discount", 150.0);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Brew Simulator", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          child: Column(
            children: [
              if (_activeStep < 3) _buildStepIndicator(),
              const SizedBox(height: 30),
              _buildActiveStepContent(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) {
        final isActive = _activeStep == index;
        final isDone = _activeStep > index;
        return Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isActive ? AppColors.primaryColor : (isDone ? AppColors.primaryColor.withValues(alpha: 0.2) : AppColors.surfaceColor),
                shape: BoxShape.circle,
              ),
              child: Text("${index + 1}", style: TextStyle(color: isActive ? Colors.white : (isDone ? AppColors.primaryColor : AppColors.greyColor), fontWeight: FontWeight.bold, fontSize: 12)),
            ),
            if (index < 2) Container(width: 40, height: 2, color: isDone ? AppColors.primaryColor : AppColors.surfaceColor),
          ],
        );
      }),
    );
  }

  Widget _buildActiveStepContent() {
    switch (_activeStep) {
      case 0: return _stepVessel();
      case 1: return _stepIngredients();
      case 2: return _stepHeat();
      case 3: return _stepBrewing();
      case 4: return _stepResult();
      default: return Container();
    }
  }

  Widget _stepVessel() {
    return Column(
      children: [
        const Text("Select Brewing Vessel", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text("The vessel choice influences the depth of flavor.", style: TextStyle(color: AppColors.greyColor, fontSize: 12)),
        const SizedBox(height: 30),
        ..._vessels.map((v) => _choiceTile(v, _selectedVessel == v, () => setState(() => _selectedVessel = v))),
        const SizedBox(height: 40),
        _actionBtn("Continue", () => setState(() => _activeStep = 1)),
      ],
    );
  }

  Widget _stepIngredients() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Center(child: Text("Choose Ingredients", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
        const SizedBox(height: 30),
        const Text("Tea Base", style: TextStyle(color: AppColors.primaryColor, fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _selectedTea,
          dropdownColor: AppColors.surfaceColor,
          decoration: InputDecoration(filled: true, fillColor: AppColors.surfaceColor, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
          items: _teas.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
          onChanged: (v) => setState(() => _selectedTea = v!),
        ),
        const SizedBox(height: 30),
        const Text("Add-ons", style: TextStyle(color: AppColors.primaryColor, fontWeight: FontWeight.bold, fontSize: 13)),
        CheckboxListTile(title: const Text("Premium Saffron ✨", style: TextStyle(fontSize: 14)), value: _addSaffron, onChanged: (v) => setState(() => _addSaffron = v!)),
        CheckboxListTile(title: const Text("Organic Cardamom 🌿", style: TextStyle(fontSize: 14)), value: _addCardamom, onChanged: (v) => setState(() => _addCardamom = v!)),
        CheckboxListTile(title: const Text("Natural Jaggery 🍯", style: TextStyle(fontSize: 14)), value: _addJaggery, onChanged: (v) => setState(() => _addJaggery = v!)),
        const SizedBox(height: 40),
        Row(children: [
          Expanded(child: _outlinedBtn("Back", () => setState(() => _activeStep = 0))),
          const SizedBox(width: 14),
          Expanded(child: _actionBtn("Continue", () => setState(() => _activeStep = 2))),
        ]),
      ],
    );
  }

  Widget _stepHeat() {
    final double normalizedTemp = (_flameTemp - 40) / 80;
    final Color flameColor = Color.lerp(Colors.orangeAccent, Colors.redAccent, normalizedTemp)!;

    return Column(
      children: [
        const Text("Adjust Brewing Temperature", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 40),
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: flameColor.withValues(alpha: 0.25),
                    blurRadius: 40,
                    spreadRadius: 10,
                  ),
                ],
              ),
            ),
            Icon(Icons.local_fire_department, size: 80, color: flameColor),
          ],
        ),
        const SizedBox(height: 10),
        Text("${_flameTemp.toStringAsFixed(0)}°C", style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.primaryColor)),
        const SizedBox(height: 30),
        Slider(
          value: _flameTemp,
          min: 40,
          max: 120,
          activeColor: AppColors.primaryColor,
          onChanged: (v) {
            final oldVal = _flameTemp.round();
            setState(() => _flameTemp = v);
            if (_flameTemp.round() != oldVal) {
              HapticFeedback.selectionClick();
            }
          },
        ),
        const SizedBox(height: 40),
        Row(children: [
          Expanded(child: _outlinedBtn("Back", () => setState(() => _activeStep = 1))),
          const SizedBox(width: 14),
          Expanded(child: _actionBtn("Start Brewing", _startBrewing)),
        ]),
      ],
    );
  }

  Widget _stepBrewing() {
    return Column(
      children: [
        const Text("Brewing your custom tea...", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 40),
        AnimatedBuilder(
          animation: _steamController,
          builder: (context, _) => SizedBox(
            width: 100,
            height: 80,
            child: CustomPaint(
              painter: SteamPainter(_steamController.value),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Icon(Icons.local_cafe, size: 80, color: AppColors.primaryColor),
        const SizedBox(height: 50),
        LinearProgressIndicator(value: _brewProgress, minHeight: 8, color: AppColors.primaryColor, backgroundColor: AppColors.surfaceColor),
        const SizedBox(height: 10),
        Text("${(_brewProgress * 100).toStringAsFixed(0)}%", style: const TextStyle(color: AppColors.greyColor)),
      ],
    );
  }

  Widget _stepResult() {
    return Stack(
      alignment: Alignment.center,
      children: [
        const Positioned.fill(child: CelebrationBurst()),
        Column(
          children: [
            const Icon(Icons.verified, size: 80, color: Colors.greenAccent),
            const SizedBox(height: 20),
            const Text("Brewing Successful!", style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 30),
            GestureDetector(
              onTap: () {
                Clipboard.setData(const ClipboardData(text: "TALHABREW"));
                HapticFeedback.lightImpact();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text("TALHABREW copied to clipboard & added to your account! 🎟️"),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: AppColors.primaryColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surfaceColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.primaryColor.withValues(alpha: 0.3)),
                  boxShadow: [
                    BoxShadow(color: AppColors.primaryColor.withValues(alpha: 0.15), blurRadius: 15, spreadRadius: 2),
                  ],
                ),
                child: const Column(
                  children: [
                    Text("Your Exclusive Reward", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    Divider(color: Colors.white10, height: 24),
                    Text(
                      "TALHABREW",
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.primaryColor, letterSpacing: 3),
                    ),
                    SizedBox(height: 8),
                    Text(
                      "TAP TO COPY • Automatic checkout discount",
                      style: TextStyle(color: AppColors.primaryColor, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),
            _actionBtn("Return Home", () => Navigator.pop(context)),
          ],
        ),
      ],
    );
  }

  Widget _choiceTile(String title, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: isSelected ? AppColors.primaryColor.withValues(alpha: 0.1) : AppColors.surfaceColor, borderRadius: BorderRadius.circular(16), border: Border.all(color: isSelected ? AppColors.primaryColor : Colors.white10)),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          Icon(isSelected ? Icons.check_circle : Icons.circle_outlined, color: isSelected ? AppColors.primaryColor : AppColors.greyColor),
        ]),
      ),
    );
  }

  Widget _actionBtn(String label, VoidCallback onTap) {
    return SizedBox(width: double.infinity, height: 54, child: ElevatedButton(onPressed: onTap, style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))), child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))));
  }

  Widget _outlinedBtn(String label, VoidCallback onTap) {
    return SizedBox(height: 54, child: OutlinedButton(onPressed: onTap, style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.primaryColor), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))), child: Text(label, style: const TextStyle(color: AppColors.primaryColor))));
  }
}

class SteamPainter extends CustomPainter {
  final double progress;
  SteamPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final double width = size.width;
    final double height = size.height;

    for (int i = 0; i < 3; i++) {
      final double offset = i * (width / 3) + (width / 6);
      final path = Path();
      path.moveTo(offset, height);
      
      for (double y = height; y >= 0; y -= 4) {
        final double relativeY = y / height;
        final double wave = sin(relativeY * 2.5 * pi - progress * 2 * pi + (i * pi / 2)) * 5.5 * relativeY;
        path.lineTo(offset + wave, y);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant SteamPainter oldDelegate) => oldDelegate.progress != progress;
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
