import 'dart:math' as math;
import 'package:flutter/material.dart';

class ConfettiOverlay extends StatefulWidget {
  final int trigger;
  const ConfettiOverlay({super.key, required this.trigger});

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<_Particle> _particles = [];
  final _random = math.Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() {
            _particles.clear();
          });
        }
      });
  }

  @override
  void didUpdateWidget(ConfettiOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger > oldWidget.trigger) {
      _spawnParticles();
      _controller.forward(from: 0.0);
    }
  }

  void _spawnParticles() {
    _particles.clear();
    final emojis = ['🎉', '✨', '🌟', '🟢', '⚡', '🏆', '🔥'];
    for (int i = 0; i < 45; i++) {
      _particles.add(
        _Particle(
          emoji: emojis[_random.nextInt(emojis.length)],
          startXRatio: _random.nextDouble(),
          startYRatio: -0.1 - _random.nextDouble() * 0.3, // Start above screen
          speed: 0.7 + _random.nextDouble() * 0.9,
          wiggleSpeed: 1.5 + _random.nextDouble() * 3.0,
          wiggleWidth: 15.0 + _random.nextDouble() * 35.0,
          scale: 0.6 + _random.nextDouble() * 0.8,
          rotationSpeed: (_random.nextDouble() - 0.5) * 5.0,
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_particles.isEmpty) return const SizedBox.shrink();

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final size = MediaQuery.of(context).size;
          final t = _controller.value;

          return Stack(
            children: _particles.map((p) {
              // Y moves from top to bottom
              final y = size.height * (p.startYRatio + t * p.speed * 1.4);
              
              // X wiggles using sine wave
              final x = size.width * p.startXRatio + math.sin(t * p.wiggleSpeed * math.pi) * p.wiggleWidth;
              
              // Fade out towards the end (last 30% of animation)
              final opacity = (1.0 - (t - 0.7) / 0.3).clamp(0.0, 1.0);
              
              // Rotation spins
              final rotation = t * p.rotationSpeed * math.pi;

              return Positioned(
                left: x,
                top: y,
                child: Opacity(
                  opacity: opacity,
                  child: Transform.translate(
                    offset: const Offset(-15, -15),
                    child: Transform.rotate(
                      angle: rotation,
                      child: Transform.scale(
                        scale: p.scale,
                        child: Text(
                          p.emoji,
                          style: const TextStyle(fontSize: 26),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class _Particle {
  final String emoji;
  final double startXRatio;
  final double startYRatio;
  final double speed;
  final double wiggleSpeed;
  final double wiggleWidth;
  final double scale;
  final double rotationSpeed;

  const _Particle({
    required this.emoji,
    required this.startXRatio,
    required this.startYRatio,
    required this.speed,
    required this.wiggleSpeed,
    required this.wiggleWidth,
    required this.scale,
    required this.rotationSpeed,
  });
}
