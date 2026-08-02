import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// A small "System Online" LED indicator with a continuous breathing
/// (pulse) animation, meant to simulate a live hardware status light.
///
/// Purely presentational — wire [isOnline] to your existing MQTT
/// connection-state variable.
class PulsingStatusLed extends StatefulWidget {
  final bool isOnline;
  final String label;

  const PulsingStatusLed({
    super.key,
    this.isOnline = true,
    this.label = 'System Online',
  });

  @override
  State<PulsingStatusLed> createState() => _PulsingStatusLedState();
}

class _PulsingStatusLedState extends State<PulsingStatusLed>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacityAnimation;
  late final Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _opacityAnimation = Tween<double>(begin: 0.35, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _glowAnimation = Tween<double>(begin: 3, end: 8).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color ledColor =
        widget.isOnline ? AppColors.statusOnline : AppColors.textSecondary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ledColor.withOpacity(
                  widget.isOnline ? _opacityAnimation.value : 1.0,
                ),
                boxShadow: widget.isOnline
                    ? [
                        BoxShadow(
                          color: ledColor.withOpacity(0.6),
                          blurRadius: _glowAnimation.value,
                          spreadRadius: 1.2,
                        ),
                      ]
                    : const [],
              ),
            );
          },
        ),
        const SizedBox(width: 6),
        Text(
          widget.isOnline ? widget.label : 'System Offline',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}
