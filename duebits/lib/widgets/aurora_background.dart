import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/duebits_theme.dart';

/// Live audio-reactive aurora background with extreme reactivity
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key});

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double pulseValue = 0.5 + (0.5 * math.sin(_pulseController.value * 2 * math.pi));
    pulseValue *= 0.15; 

    // Dramatically increased scale and glow
    final double scale = 1.0 + (pulseValue * 1.8);
    final double opacityBoost = (pulseValue * 0.15).clamp(0.0, 0.2);

    return IgnorePointer(
      child: SizedBox.expand(
        child: Stack(
          children: [
            Positioned(
              top: -100,
              left: -60,
              child: _GlowOrb(
                size: 600 * scale,
                color: DuebitsColors.greenPri.withOpacity(0.08 + opacityBoost),
              ),
            ),
            Positioned(
              top: MediaQuery.of(context).size.height * 0.4,
              right: -150,
              child: _GlowOrb(
                size: 650 * scale,
                color: DuebitsColors.purple.withOpacity(0.08 + opacityBoost),
              ),
            ),
            Positioned(
              bottom: -120,
              left: MediaQuery.of(context).size.width * 0.2,
              child: _GlowOrb(
                size: 500 * scale,
                color: DuebitsColors.blue.withOpacity(0.08 + opacityBoost),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  final double size;
  final Color color;
  const _GlowOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 80), // Fast reaction
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, Colors.transparent],
          stops: const [0.0, 0.7],
        ),
      ),
    );
  }
}
