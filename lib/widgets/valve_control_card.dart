import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Manual valve control card. Displays the current valve state and lets
/// the user toggle it via [onToggle]. When the valve is open, the
/// control pulses with a soft glowing shadow to indicate active water
/// flow.
///
/// This widget does not open/close the valve itself — wire [onToggle]
/// to your existing MQTT publish / state-update function, and bind
/// [isValveOpen] to your existing state variable.
class ValveControlCard extends StatefulWidget {
  final bool isValveOpen;
  final VoidCallback onToggle;

  const ValveControlCard({
    super.key,
    required this.isValveOpen,
    required this.onToggle,
  });

  @override
  State<ValveControlCard> createState() => _ValveControlCardState();
}

class _ValveControlCardState extends State<ValveControlCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glowController;
  late final Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(begin: 10, end: 26).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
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
      child: Row(
        children: [
          Icon(
            Icons.plumbing_outlined,
            color: widget.isValveOpen
                ? AppColors.accentOrange
                : AppColors.textSecondary,
            size: 26,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Manual Valve Control',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    widget.isValveOpen ? 'Water is flowing' : 'Valve closed',
                    key: ValueKey<bool>(widget.isValveOpen),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          _buildToggle(),
        ],
      ),
    );
  }

  Widget _buildToggle() {
    return GestureDetector(
      onTap: widget.onToggle,
      child: AnimatedBuilder(
        animation: _glowAnimation,
        builder: (context, child) {
          return AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            width: 64,
            height: 36,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: widget.isValveOpen
                  ? AppColors.accentOrange
                  : AppColors.borderLight,
              boxShadow: widget.isValveOpen
                  ? [
                      BoxShadow(
                        color: AppColors.accentOrange.withOpacity(0.45),
                        blurRadius: _glowAnimation.value,
                        spreadRadius: _glowAnimation.value / 6,
                      ),
                    ]
                  : const [],
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOut,
              alignment: widget.isValveOpen
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.power_settings_new,
                  size: 16,
                  color: widget.isValveOpen
                      ? AppColors.accentOrange
                      : AppColors.textSecondary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
