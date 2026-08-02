import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Paints two overlapping sine waves to simulate a liquid surface.
///
/// [levelFraction] is 0.0 (empty) to 1.0 (full).
/// [wavePhase] drives the horizontal motion of the waves and should be
/// fed continuously by an AnimationController running 0 -> 2*pi on a
/// repeating loop, so the surface appears to gently move at all times.
class LiquidWavePainter extends CustomPainter {
  final double levelFraction;
  final double wavePhase;
  final Color waveColor;
  final Color waveColorSecondary;

  LiquidWavePainter({
    required this.levelFraction,
    required this.wavePhase,
    required this.waveColor,
    required this.waveColorSecondary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double waterHeight =
        size.height * (1 - levelFraction.clamp(0.0, 1.0));

    // Back wave (softer, slightly out of phase)
    _drawWave(
      canvas: canvas,
      size: size,
      baseY: waterHeight + 4,
      color: waveColorSecondary.withOpacity(0.55),
      amplitude: 6,
      waveLength: size.width * 0.9,
      phaseShift: wavePhase * 0.8,
    );

    // Front wave (primary state color)
    _drawWave(
      canvas: canvas,
      size: size,
      baseY: waterHeight,
      color: waveColor,
      amplitude: 8,
      waveLength: size.width * 1.15,
      phaseShift: wavePhase,
    );
  }

  void _drawWave({
    required Canvas canvas,
    required Size size,
    required double baseY,
    required Color color,
    required double amplitude,
    required double waveLength,
    required double phaseShift,
  }) {
    final Paint paint = Paint()..color = color;
    final Path path = Path();

    path.moveTo(0, baseY);
    for (double x = 0; x <= size.width; x++) {
      final double y =
          baseY + amplitude * math.sin((2 * math.pi * x / waveLength) + phaseShift);
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant LiquidWavePainter oldDelegate) {
    return oldDelegate.levelFraction != levelFraction ||
        oldDelegate.wavePhase != wavePhase ||
        oldDelegate.waveColor != waveColor ||
        oldDelegate.waveColorSecondary != waveColorSecondary;
  }
}
