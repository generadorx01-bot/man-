import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class FlashyIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color color;

  const FlashyIcon({
    super.key,
    required this.icon,
    this.size = 64,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 2,
      height: size * 2,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 1. Rotating Sunburst / Rays
          Container(
            width: size * 1.8,
            height: size * 1.8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                colors: [
                  color.withOpacity(0.0),
                  color.withOpacity(0.2),
                  color.withOpacity(0.0),
                  color.withOpacity(0.2),
                  color.withOpacity(0.0),
                  color.withOpacity(0.2),
                  color.withOpacity(0.0),
                ],
              ),
            ),
          )
              .animate(onPlay: (controller) => controller.repeat())
              .rotate(duration: 4000.ms),

          // 2. Pulsing Glow Ring
          Container(
            width: size * 1.2,
            height: size * 1.2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.4),
                  blurRadius: 20,
                  spreadRadius: 5,
                )
              ],
            ),
          )
              .animate(onPlay: (controller) => controller.repeat(reverse: true))
              .scale(
                  duration: 800.ms,
                  begin: const Offset(0.8, 0.8),
                  end: const Offset(1.2, 1.2),
                  curve: Curves.easeInOut),

          // 3. The Icon itself (Shake + Float + Shimmer)
          Icon(icon, color: color, size: size)
              .animate(onPlay: (controller) => controller.repeat())
              .shimmer(
                  duration: 1500.ms,
                  color: Colors.white,
                  angle: 0.5) // Frequent shine
              .animate(onPlay: (controller) => controller.repeat(reverse: true))
              .scale(
                  duration: 600.ms,
                  begin: const Offset(1.0, 1.0),
                  end: const Offset(1.1, 1.1), // Heartbeat
                  curve: Curves.easeInOutBack) // Bouncy curve
              .moveY(
                  duration: 2000.ms,
                  begin: -5,
                  end: 5,
                  curve: Curves.easeInOutQuad), // Float
        ],
      ),
    );
  }
}
