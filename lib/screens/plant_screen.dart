import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import '../services/plant_service.dart';

// ─────────────────────────────────────────────────────────────
//  Konstanta asset
// ─────────────────────────────────────────────────────────────
const _kSiram1 = 'assets/images/icons/siram1.png';
const _kSiram2 = 'assets/images/icons/siram2.png';
const _kSiram3 = 'assets/images/icons/siram 3.png';
const _kAwan = 'assets/images/icons/awan.png';
const _kPohon = [
  'assets/images/icons/pohon1.png',
  'assets/images/icons/pohon2.png',
  'assets/images/icons/pohon3.png',
];

enum _MascotState { idle, walking, watering, returning }

class PlantScreen extends StatefulWidget {
  const PlantScreen({super.key});
  @override
  State<PlantScreen> createState() => _PlantScreenState();
}

class _PlantScreenState extends State<PlantScreen>
    with TickerProviderStateMixin {
  final PlantService _plantService = PlantService();
  String? _plantId;
  int _waterCount = 0;
  int _totalWater = 0;
  int _treeStage = 0;
  bool _canClaim = false;
  bool _isClaiming = false;
  bool _isLoading = true;
  int _claimedCoins = 0;

  // ── Animasi ──────────────────────────────────────────────────
  late AnimationController _cloudCtrl1, _cloudCtrl2;
  late Animation<double> _cloud1Anim, _cloud2Anim;

  _MascotState _mascotState = _MascotState.idle;
  bool _mascotFlipped = false;

  late AnimationController _mascotWalkCtrl;
  late Animation<double> _mascotPosAnim;

  late AnimationController _growCtrl;
  late Animation<double> _growAnim;

  late AnimationController _idleBounceCtrl;
  late Animation<double> _idleBounceAnim;

  late AnimationController _waterShakeCtrl;
  late Animation<double> _waterShakeAnim;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  void _setupAnimations() {
    _cloudCtrl1 =
        AnimationController(vsync: this, duration: const Duration(seconds: 22))
          ..repeat(reverse: true);
    _cloud1Anim = Tween<double>(begin: -0.05, end: 0.08)
        .animate(CurvedAnimation(parent: _cloudCtrl1, curve: Curves.easeInOut));

    _cloudCtrl2 =
        AnimationController(vsync: this, duration: const Duration(seconds: 28))
          ..repeat(reverse: true);
    _cloud2Anim = Tween<double>(begin: 0.55, end: 0.65)
        .animate(CurvedAnimation(parent: _cloudCtrl2, curve: Curves.easeInOut));

    _mascotWalkCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400));
    _mascotPosAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _mascotWalkCtrl, curve: Curves.easeInOut));

    _growCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _growAnim = Tween<double>(begin: 0.7, end: 1.0)
        .animate(CurvedAnimation(parent: _growCtrl, curve: Curves.elasticOut));

    _idleBounceCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _idleBounceAnim = Tween<double>(begin: 0, end: -6).animate(
        CurvedAnimation(parent: _idleBounceCtrl, curve: Curves.easeInOut));

    _waterShakeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 120));
    _waterShakeAnim = Tween<double>(begin: -4, end: 4).animate(
        CurvedAnimation(parent: _waterShakeCtrl, curve: Curves.easeInOut));
  }

  Future<void> _loadData() async {
    final user = context.read<AuthService>().currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    await _plantService.initializeUserPlants(user.id);
    final prefs = await SharedPreferences.getInstance();
    final key = 'siram_${user.id}';
    final today = _todayKey();
    final lastDay = prefs.getString('${key}_day') ?? '';
    if (lastDay != today) {
      await prefs.setString('${key}_day', today);
      await prefs.setInt('${key}_water', 0);
    }

    final savedStage = prefs.getInt('${key}_stage') ?? 0;
    setState(() {
      _waterCount = prefs.getInt('${key}_water') ?? 0;
      _totalWater = prefs.getInt('${key}_total') ?? 0;
      _treeStage = savedStage;
      _claimedCoins = prefs.getInt('${key}_coins') ?? 0;
      _canClaim = (prefs.getBool('${key}_claim') ?? false) && savedStage >= 2;
      _isLoading = false;
    });
    _mascotPosAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _mascotWalkCtrl, curve: Curves.easeInOut));
    _mascotWalkCtrl.value = 0.0;
  }

  String _todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  Future<void> _saveData() async {
    final user = context.read<AuthService>().currentUser;
    if (user == null) return;
    final prefs = await SharedPreferences.getInstance();
    final key = 'siram_${user.id}';
    await prefs.setInt('${key}_water', _waterCount);
    await prefs.setInt('${key}_total', _totalWater);
    await prefs.setInt('${key}_stage', _treeStage);
    await prefs.setInt('${key}_coins', _claimedCoins);
    await prefs.setBool('${key}_claim', _canClaim);
    await prefs.setString('${key}_day', _todayKey());
  }

  // ─────────────────────────────────────────────────────────────
  //  Logika siram
  // ─────────────────────────────────────────────────────────────
  Future<void> _onWaterTap() async {
    if (_mascotState != _MascotState.idle) return;
    
    // Jika fase 3, otomatis klaim dan reset
    if (_treeStage >= 2 && _waterCount >= 4) {
      setState(() => _canClaim = true);
      // Auto klaim dan reset
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _onClaimTap(); // Otomatis klaim dan reset ke fase 1
      });
      return;
    }

    HapticFeedback.mediumImpact();
    await _runWateringAnimation();
    setState(() {
      _waterCount++;
      _totalWater++;
    });

    if (_totalWater % 4 == 0 && _treeStage < 2) await _growTree();
    await _saveData();
  }

  Future<void> _runWateringAnimation() async {
    setState(() {
      _mascotState = _MascotState.walking;
      _mascotFlipped = false;
    });
    _mascotWalkCtrl.value = 0.0;
    await _mascotWalkCtrl.forward();

    setState(() => _mascotState = _MascotState.watering);
    for (int i = 0; i < 4; i++) {
      await _waterShakeCtrl.forward();
      await _waterShakeCtrl.reverse();
    }

    setState(() {
      _mascotState = _MascotState.returning;
      _mascotFlipped = true;
    });
    await _mascotWalkCtrl.reverse();

    setState(() {
      _mascotState = _MascotState.idle;
      _mascotFlipped = false;
    });
  }

  Future<void> _growTree() async {
    setState(() => _treeStage = (_treeStage + 1).clamp(0, 2));
    _growCtrl.reset();
    await _growCtrl.forward();
    HapticFeedback.heavyImpact();
    if (_treeStage >= 2) {
      _showSnack('🌳 Pohon dewasa! Sekarang bisa klaim poin! 🎉');
    } else {
      _showSnack('🌱 Pohon tumbuh! Tahap ${_treeStage + 1}');
    }
  }

  Future<void> _onClaimTap() async {
    if (!_canClaim || _isClaiming || _treeStage < 2) return;
    setState(() => _isClaiming = true);
    await Future.delayed(const Duration(milliseconds: 600));
    setState(() {
      _canClaim = false;
      _waterCount = 0;
      _claimedCoins += 20;
      _treeStage = 0; // Reset ke fase 1 setelah klaim
      _isClaiming = false;
    });
    await _saveData();
    HapticFeedback.heavyImpact();
    _showClaimDialog(20);
  }

  void _showClaimDialog(int coins) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🎉', style: TextStyle(fontSize: 56)),
              const SizedBox(height: 12),
              const Text('Selamat anda mendapatkan 20 poin',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Oke',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor: const Color(0xFF2E7D32),
    ));
  }

  // ─────────────────────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF87CEEB),
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF87CEEB),
      body: SafeArea(
        child: Column(
          children: [
            // ═══════════════════════════════════════════════════════
            //  BAGIAN BAWAH — hanya langit, pohon, maskot, rumput
            // ═══════════════════════════════════════════════════════════
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final h = constraints.maxHeight;

                  final treeLeft = w * 0.35;
                  final treeBottom = h * 0.15;
                  final mascotIdleRight = w * 0.06;
                  final mascotBottom = h * 0.13;
                  final mascotSize = w * 0.30;
                  final mascotWaterLeft = treeLeft + w * 0.02;

                  return Stack(
                    children: [
                      // Langit gradient
                      Positioned.fill(
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF87CEEB), Color(0xFFB0E0E6)],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ),

                      // Awan 1
                      AnimatedBuilder(
                        animation: _cloud1Anim,
                        builder: (_, child) => Positioned(
                          left: w * (0.05 + _cloud1Anim.value * 0.12),
                          top: h * 0.04,
                          child: child!,
                        ),
                        child: Opacity(
                          opacity: 0.92,
                          child: Image.asset(_kAwan,
                              width: w * 0.30,
                              errorBuilder: (_, __, ___) =>
                                  _cloudFallback(w * 0.28)),
                        ),
                      ),

                      // Awan 2
                      AnimatedBuilder(
                        animation: _cloud2Anim,
                        builder: (_, child) => Positioned(
                          left: w * _cloud2Anim.value,
                          top: h * 0.10,
                          child: child!,
                        ),
                        child: Opacity(
                          opacity: 0.85,
                          child: Image.asset(_kAwan,
                              width: w * 0.22,
                              errorBuilder: (_, __, ___) =>
                                  _cloudFallback(w * 0.22)),
                        ),
                      ),

                      // Rumput
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: h * 0.35,
                        child: CustomPaint(painter: _GrassPainter()),
                      ),

                      // Pohon
                      AnimatedBuilder(
                        animation: _growAnim,
                        builder: (_, child) => Positioned(
                          left: treeLeft,
                          bottom: treeBottom,
                          child: Transform.scale(
                            alignment: Alignment.bottomCenter,
                            scale:
                                _growCtrl.isAnimating ? _growAnim.value : 1.0,
                            child: child,
                          ),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 500),
                          transitionBuilder: (child, anim) => ScaleTransition(
                            scale: anim,
                            alignment: Alignment.bottomCenter,
                            child: child,
                          ),
                          child: Image.asset(
                            _kPohon[_treeStage.clamp(0, 2)],
                            key: ValueKey(_treeStage),
                            width: w * 0.35,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) =>
                                _treeFallback(_treeStage),
                          ),
                        ),
                      ),

                      // Maskot
                      _buildMascot(
                        screenWidth: w,
                        screenHeight: h,
                        mascotSize: mascotSize,
                        mascotIdleRight: mascotIdleRight,
                        mascotBottom: mascotBottom,
                        mascotWaterLeft: mascotWaterLeft,
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  //  Widget maskot
  // ─────────────────────────────────────────────────────────────
  Widget _buildMascot({
    required double screenWidth,
    required double screenHeight,
    required double mascotSize,
    required double mascotIdleRight,
    required double mascotBottom,
    required double mascotWaterLeft,
  }) {
    String asset;
    switch (_mascotState) {
      case _MascotState.walking:
      case _MascotState.returning:
        asset = _kSiram2;
        break;
      case _MascotState.watering:
        asset = _kSiram3;
        break;
      case _MascotState.idle:
        asset = _kSiram1;
        break;
    }

    return AnimatedBuilder(
      animation:
          Listenable.merge([_mascotWalkCtrl, _idleBounceCtrl, _waterShakeCtrl]),
      builder: (_, __) {
        double mascotLeft;
        if (_mascotState == _MascotState.idle) {
          mascotLeft = screenWidth - mascotSize - mascotIdleRight;
        } else if (_mascotState == _MascotState.watering) {
          mascotLeft = mascotWaterLeft;
        } else {
          final progress = _mascotPosAnim.value;
          final fromX = screenWidth - mascotSize - mascotIdleRight;
          mascotLeft = fromX + (mascotWaterLeft - fromX) * progress;
        }

        double offsetY = 0, offsetX = 0;
        if (_mascotState == _MascotState.idle) {
          offsetY = _idleBounceAnim.value;
        } else if (_mascotState == _MascotState.watering) {
          offsetX = _waterShakeAnim.value;
        }

        return Positioned(
          left: mascotLeft + offsetX,
          bottom: mascotBottom + offsetY,
          child: GestureDetector(
            onTap: _mascotState == _MascotState.idle ? _onWaterTap : null,
            child: Transform.flip(
              flipX: _mascotFlipped,
              child: Image.asset(
                asset,
                width: mascotSize,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Container(
                  width: mascotSize,
                  height: mascotSize,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E7D32).withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child:
                      const Icon(Icons.eco, color: Color(0xFF2E7D32), size: 48),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _cloudFallback(double size) => Container(
        width: size,
        height: size * 0.5,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.85),
          borderRadius: BorderRadius.circular(size * 0.25),
        ),
      );

  Widget _treeFallback(int stage) {
    const labels = ['🌱', '🌿', '🌳'];
    return Text(labels[stage.clamp(0, 2)],
        style: const TextStyle(fontSize: 64));
  }

  @override
  void dispose() {
    _cloudCtrl1.dispose();
    _cloudCtrl2.dispose();
    _mascotWalkCtrl.dispose();
    _growCtrl.dispose();
    _idleBounceCtrl.dispose();
    _waterShakeCtrl.dispose();
    super.dispose();
  }
}

// ─────────────────────────────────────────────────────────────
//  CustomPainter rumput
// ─────────────────────────────────────────────────────────────
class _GrassPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.55, size.width, size.height * 1),
      Paint()..color = const Color(0xFF8B6914),
    );

    final grassPaint = Paint()..color = const Color(0xFF4CAF50);
    final path = Path();
    path.moveTo(0, size.height * 0.45);
    double x = 0;
    const waveWidth = 40.0, waveHeight = 10.0;
    bool up = true;
    while (x < size.width) {
      path.relativeQuadraticBezierTo(
          waveWidth / 2, up ? -waveHeight : waveHeight, waveWidth, 0);
      up = !up;
      x += waveWidth;
    }
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    canvas.drawPath(path, grassPaint);

    final darkGrass = Paint()..color = const Color(0xFF388E3C);
    final path2 = Path();
    path2.moveTo(0, size.height * 0.60);
    x = 0;
    up = false;
    while (x < size.width) {
      path2.relativeQuadraticBezierTo(waveWidth / 2,
          up ? -waveHeight * 0.6 : waveHeight * 0.6, waveWidth, 0);
      up = !up;
      x += waveWidth;
    }
    path2.lineTo(size.width, size.height);
    path2.lineTo(0, size.height);
    path2.close();
    canvas.drawPath(path2, darkGrass);
  }

  @override
  bool shouldRepaint(_GrassPainter old) => false;
}
