import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'liquid_wave_painter.dart';

/// Primary focal point of the dashboard: a large circular liquid-wave
/// indicator reflecting [currentWaterLevel] (0-100).
///
/// - The wave animates continuously (simulated liquid motion) via an
///   internal repeating AnimationController.
/// - The percentage counts up/down smoothly whenever [currentWaterLevel]
///   changes, using TweenAnimationBuilder.
/// - Below [criticalThreshold] the wave and outer ring smoothly
///   transition to the accent warning color; above it, a calm safe
///   color is used.
///
/// This widget is fully presentational — bind [currentWaterLevel] to
/// your existing state variable. No backend/MQTT logic lives here.
class WaterLevelCard extends StatefulWidget {
  final int currentWaterLevel;
  final int criticalThreshold;

  const WaterLevelCard({
    super.key,
    required this.currentWaterLevel,
    this.criticalThreshold = 20,
  });

  @override
  State<WaterLevelCard> createState() => _WaterLevelCardState();
}

class _WaterLevelCardState extends State<WaterLevelCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  bool get _isCritical => widget.currentWaterLevel < widget.criticalThreshold;

  Color get _primaryStateColor =>
      _isCritical ? AppColors.accentOrange : AppColors.safeTeal;

  Color get _secondaryStateColor =>
      _isCritical ? AppColors.accentOrangeSoft : AppColors.safeBlue;

  @override
  Widget build(BuildContext context) {
    final double clampedLevel =
        widget.currentWaterLevel.clamp(0, 100).toDouble();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.cardLight,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'WATER LEVEL',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          AnimatedContainer(
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeInOut,
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _primaryStateColor, width: 3),
              boxShadow: [
                BoxShadow(
                  color:
                      _primaryStateColor.withOpacity(_isCritical ? 0.35 : 0.18),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: ClipOval(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(color: AppColors.cardLight),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: 0,
                      end: clampedLevel / 100,
                    ),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeInOutCubic,
                    builder: (context, animatedFraction, child) {
                      return AnimatedBuilder(
                        animation: _waveController,
                        builder: (context, _) {
                          return CustomPaint(
                            size: const Size(220, 220),
                            painter: LiquidWavePainter(
                              levelFraction: animatedFraction,
                              wavePhase: _waveController.value * 2 * 3.14159,
                              waveColor: _primaryStateColor.withOpacity(0.85),
                              waveColorSecondary: _secondaryStateColor,
                            ),
                          );
                        },
                      );
                    },
                  ),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: clampedLevel),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeInOutCubic,
                    builder: (context, animatedValue, child) {
                      return Text(
                        '${animatedValue.round()}%',
                        style: const TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Text(
              _isCritical ? 'CRITICAL — REFILL REQUIRED' : 'LEVEL NOMINAL',
              key: ValueKey<bool>(_isCritical),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: _primaryStateColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
