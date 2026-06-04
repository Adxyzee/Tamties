import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/plant_progress.dart';
import '../services/plant_service.dart';
import '../services/accessibility_tts_service.dart';

class PlantWidget extends StatefulWidget {
  final PlantProgress plant;
  final Function(PlantProgress)? onWatered;
  final bool showAnimation;
  final Function()? onWateringStart;

  const PlantWidget({
    super.key,
    required this.plant,
    this.onWatered,
    this.showAnimation = true,
    this.onWateringStart,
  });

  @override
  State<PlantWidget> createState() => _PlantWidgetState();
}

class _PlantWidgetState extends State<PlantWidget>
    with TickerProviderStateMixin {
  late AnimationController _waterAnimationController;
  late AnimationController _growthAnimationController;
  late Animation<double> _waterScaleAnimation;
  late Animation<double> _growthAnimation;
  bool _isWatering = false;

  @override
  void initState() {
    super.initState();
    
    _waterAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _growthAnimationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    _waterScaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _waterAnimationController,
      curve: Curves.elasticOut,
    ));
    
    _growthAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _growthAnimationController,
      curve: Curves.elasticOut,
    ));
    
    // Trigger growth animation when widget loads
    if (widget.showAnimation) {
      Future.delayed(const Duration(milliseconds: 300), () {
        _growthAnimationController.forward();
      });
    }
  }

  @override
  void dispose() {
    _waterAnimationController.dispose();
    _growthAnimationController.dispose();
    super.dispose();
  }

  Future<void> _waterPlant() async {
    if (_isWatering || !widget.plant.canWater) return;
    
    setState(() => _isWatering = true);
    HapticFeedback.lightImpact();
    
    // Trigger watering animation callback
    widget.onWateringStart?.call();
    
    // Play water animation
    await _waterAnimationController.forward();
    
    // Water the plant
    final plantService = PlantService();
    final updatedPlant = await plantService.waterPlant(widget.plant.id);
    
    if (updatedPlant != null) {
      // TTS feedback
      final tts = AccessibilityTtsService();
      if (updatedPlant.readyToAdvance && updatedPlant.nextStage != null) {
        tts.speak('Tanaman ${widget.plant.plantNumber} naik ke ${updatedPlant.nextStage!.displayName}!');
      } else if (updatedPlant.isCompleted) {
        tts.speak('Tanaman ${widget.plant.plantNumber} panen! Dapat 20 koin!');
      } else {
        tts.speak('Tanaman ${widget.plant.plantNumber} disiram. ${updatedPlant.dailyWaterCount} dari 1 kali hari ini.');
      }
      
      widget.onWatered?.call(updatedPlant);
    }
    
    await _waterAnimationController.reverse();
    setState(() => _isWatering = false);
  }

  String _getPlantAsset() {
    switch (widget.plant.plantNumber) {
      case 1:
        return 'assets/images/icons/pohon1.png';
      case 2:
        return 'assets/images/icons/pohon2.png';
      case 3:
        return 'assets/images/icons/pohon3.png';
      default:
        return 'assets/images/icons/pohon1.png';
    }
  }

  String _getWaterAsset() {
    switch (widget.plant.plantNumber) {
      case 1:
        return 'assets/images/icons/siram1.png';
      case 2:
        return 'assets/images/icons/siram2.png';
      case 3:
        return 'assets/images/icons/siram3.png';
      default:
        return 'assets/images/icons/siram1.png';
    }
  }

  String _getStageEmoji() {
    switch (widget.plant.currentStage) {
      case PlantStage.seed:
        return '�';
      case PlantStage.sprout:
        return '�';
      case PlantStage.growing:
        return '�';
      case PlantStage.mature:
        return '🌳';
      case PlantStage.flowering:
        return '🌸';
      case PlantStage.fruiting:
        return '🍎';
      case PlantStage.harvest:
        return '🎉';
    }
  }

  Color _getStageColor() {
    switch (widget.plant.currentStage) {
      case PlantStage.seed:
        return Colors.brown;
      case PlantStage.sprout:
        return Colors.lightGreen;
      case PlantStage.growing:
        return Colors.green;
      case PlantStage.mature:
        return Colors.green[800]!;
      case PlantStage.flowering:
        return Colors.pink;
      case PlantStage.fruiting:
        return Colors.orange;
      case PlantStage.harvest:
        return Colors.yellow[600]!;
    }
  }

  IconData _getStageIcon() {
    switch (widget.plant.currentStage) {
      case PlantStage.seed:
        return Icons.grain;
      case PlantStage.sprout:
        return Icons.eco;
      case PlantStage.growing:
        return Icons.nature;
      case PlantStage.mature:
        return Icons.park;
      case PlantStage.flowering:
        return Icons.local_florist;
      case PlantStage.fruiting:
        return Icons.yard;
      case PlantStage.harvest:
        return Icons.celebration;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_waterScaleAnimation, _growthAnimation]),
      builder: (context, child) {
        return Transform.scale(
          scale: _isWatering ? _waterScaleAnimation.value : _growthAnimation.value,
          child: Card(
            elevation: widget.plant.isCompleted ? 8 : 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: widget.plant.isCompleted 
                    ? Colors.yellow[600]! 
                    : _getStageColor().withOpacity(0.3),
                width: widget.plant.isCompleted ? 3 : 1,
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: widget.plant.isCompleted
                      ? [Colors.yellow[50]!, Colors.orange[50]!]
                      : [Colors.green[50]!, Colors.green[100]!],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Tanaman ${widget.plant.plantNumber}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: widget.plant.isCompleted 
                                ? Colors.orange[800]
                                : Colors.green[800],
                          ),
                        ),
                        if (widget.plant.isCompleted)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.yellow[600],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'PANEN!',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Plant Display
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: _getStageColor().withOpacity(0.1),
                        borderRadius: BorderRadius.circular(50),
                        border: Border.all(
                          color: _getStageColor().withOpacity(0.3),
                          width: 3,
                        ),
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          _getPlantAsset(),
                          width: 94,
                          height: 94,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Text(
                            _getStageEmoji(),
                            style: const TextStyle(fontSize: 40),
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Stage Info
                    Row(
                      children: [
                        Icon(
                          _getStageIcon(),
                          color: _getStageColor(),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.plant.currentStage.displayName,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: _getStageColor(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Progress Bar
                    if (!widget.plant.isCompleted) ...[
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Progress Siram Hari Ini',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              Text(
                                '${widget.plant.dailyWaterCount}/${widget.plant.maxDailyWater}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: _getStageColor(),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          LinearProgressIndicator(
                            value: widget.plant.progressPercentage,
                            backgroundColor: Colors.grey[300],
                            valueColor: AlwaysStoppedAnimation<Color>(_getStageColor()),
                            minHeight: 6,
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 12),
                      
                      // Water Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: widget.plant.canWater && !_isWatering 
                              ? _waterPlant 
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: widget.plant.canWater
                                ? _getStageColor()
                                : Colors.grey[400],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                            elevation: widget.plant.canWater ? 4 : 0,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_isWatering)
                                const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              else
                                Image.asset(
                                  _getWaterAsset(),
                                  width: 24,
                                  height: 24,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.water_drop,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                              const SizedBox(width: 8),
                              Text(
                                _isWatering ? 'Menyiram...' : 'Siram',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ] else ...[
                      // Completed Plant Info
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.yellow[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.celebration, color: Colors.orange),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Panen Selesai! +${widget.plant.coinsEarned} koin',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
