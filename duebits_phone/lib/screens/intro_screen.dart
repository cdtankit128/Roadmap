import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class FloatingBit {
  final double x;
  final double speed;
  final double delay;
  final double size;
  final String text;

  FloatingBit({
    required this.x,
    required this.speed,
    required this.delay,
    required this.size,
    required this.text,
  });
}

class IntroScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const IntroScreen({super.key, required this.onComplete});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> with TickerProviderStateMixin {
  late AnimationController _masterController;
  late AnimationController _bitsController;
  late AnimationController _breatheController;

  final List<FloatingBit> _bits = [];
  bool _isSkipping = false;

  // Colors matching the HTML theme
  static const colorGold1 = Color(0xFFCAA86B);
  static const colorGold2 = Color(0xFFF3DFA8);
  static const colorMuted = Color(0xFF8C8778);

  @override
  void initState() {
    super.initState();

    // Generate floating bits (exactly 14 bits as in the HTML)
    final random = Random();
    for (int i = 0; i < 14; i++) {
      _bits.add(FloatingBit(
        x: 0.02 + random.nextDouble() * 0.96,
        speed: 5.0 + random.nextDouble() * 5.0,
        delay: random.nextDouble() * 6.0,
        size: 10.0 + random.nextDouble() * 8.0,
        text: random.nextBool() ? '1' : '0',
      ));
    }

    // Bits animation controller (repeating loop)
    _bitsController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    // Breathe animation controller (repeating loop)
    _breatheController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);

    // Master controller running the full sequence (5000ms duration)
    _masterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5000),
    );

    _masterController.forward().then((_) {
      if (!_isSkipping) {
        _finishIntro();
      }
    });
  }

  @override
  void dispose() {
    _bitsController.dispose();
    _breatheController.dispose();
    _masterController.dispose();
    super.dispose();
  }

  void _finishIntro() {
    setState(() => _isSkipping = true);
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF050506),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finishIntro,
        child: Stack(
          children: [
            // Stage radial gradient background matching the HTML stage
            Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.0, -0.24), // matching ellipse at 50% 38%
                  radius: 1.2,
                  colors: [
                    Color(0xFF131110),
                    Color(0xFF050506),
                  ],
                  stops: [0.0, 0.72],
                ),
              ),
            ),

            // Drifting binary digits ("bits")
            AnimatedBuilder(
              animation: _bitsController,
              builder: (context, child) {
                return Stack(
                  children: _bits.map((bit) {
                    final y = (1.0 - ((_bitsController.value + bit.delay / 6.0) % 1.0));
                    double edgeFade = 1.0;
                    if (y < 0.12) {
                      edgeFade = y / 0.12;
                    } else if (y > 0.88) {
                      edgeFade = (1.0 - y) / 0.12;
                    }

                    return Positioned(
                      left: bit.x * size.width,
                      bottom: y * size.height,
                      child: Opacity(
                        opacity: edgeFade * 0.05,
                        child: Text(
                          bit.text,
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: bit.size,
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),

            // Skip button
            Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              right: 24,
              child: TextButton(
                onPressed: _finishIntro,
                style: TextButton.styleFrom(
                  foregroundColor: colorMuted,
                  textStyle: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.5,
                  ),
                ),
                child: const Text('SKIP'),
              ),
            ),

            // Main Animation Sequence
            AnimatedBuilder(
              animation: Listenable.merge([_masterController, _breatheController]),
              builder: (context, child) {
                final elapsedMs = _masterController.value * 5000.0;

                // 1. Wave Row Animation (0.0s to 2.45s)
                final showWaveRow = elapsedMs <= 2450.0;
                double waveRowOpacity = 1.0;
                double waveRowScale = 1.0;
                if (elapsedMs > 2400.0) {
                  final progress = ((elapsedMs - 2400.0) / 50.0).clamp(0.0, 1.0);
                  waveRowOpacity = 1.0 - progress;
                  waveRowScale = 1.0 - (0.06 * progress); // scales down to 0.94
                }

                // 2. Gold transition progress (3.35s to 3.85s)
                double goldOpacity = 0.0;
                if (elapsedMs > 3350.0) {
                  goldOpacity = ((elapsedMs - 3350.0) / 500.0).clamp(0.0, 1.0);
                }

                // Apply breathe animation after 4.75s (4750ms)
                if (elapsedMs >= 4750.0) {
                  final breatheFactor = _breatheController.value;
                  // Breath scale adjusts opacity slightly between 0.85 and 1.0
                  goldOpacity = goldOpacity * (0.85 + 0.15 * breatheFactor);
                }

                // 3. Underline progress (3.35s to 4.05s)
                double underlineWidth = 0.0;
                if (elapsedMs > 3350.0) {
                  underlineWidth = ((elapsedMs - 3350.0) / 700.0).clamp(0.0, 1.0) * 110.0;
                }

                // 4. Tagline progress (4.05s to 4.85s)
                double taglineOpacity = 0.0;
                if (elapsedMs > 4050.0) {
                  taglineOpacity = ((elapsedMs - 4050.0) / 800.0).clamp(0.0, 1.0);
                }

                // 5. Shimmer progress (1.4s starting at 3.35s)
                double shimmerProgress = 0.0;
                if (elapsedMs > 3350.0) {
                  shimmerProgress = ((elapsedMs - 3350.0) / 1400.0).clamp(0.0, 1.0);
                }

                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Stage 1: Wave & Ticks
                      if (showWaveRow)
                        Opacity(
                          opacity: waveRowOpacity,
                          child: Transform.scale(
                            scale: waveRowScale,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 18),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // Left Tick
                                  CustomPaint(
                                    size: const Size(14, 16),
                                    painter: TickPainter(isLeft: true, opacity: 1.0),
                                  ),
                                  const SizedBox(width: 10),
                                  // Wave Path
                                  Expanded(
                                    child: SizedBox(
                                      height: 70,
                                      child: CustomPaint(
                                        painter: WavePainter(
                                          elapsedMs: elapsedMs.clamp(0.0, 2400.0),
                                          opacity: waveRowOpacity,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  // Right Tick
                                  CustomPaint(
                                    size: const Size(14, 16),
                                    painter: TickPainter(isLeft: false, opacity: 1.0),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                      if (showWaveRow) const SizedBox(height: 26),

                      // Stage 2: Wordmark with Stack layering
                      SizedBox(
                        height: 44,
                        width: size.width,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // White Base (Individual staggered letters)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                StaggeredLetter(char: 'D', elapsedMs: elapsedMs, letterDelayMs: 0.0 * 55.0),
                                StaggeredLetter(char: 'U', elapsedMs: elapsedMs, letterDelayMs: 1.0 * 55.0),
                                StaggeredLetter(char: 'E', elapsedMs: elapsedMs, letterDelayMs: 2.0 * 55.0),
                                StaggeredLetter(char: 'B', elapsedMs: elapsedMs, letterDelayMs: 3.0 * 55.0),
                                StaggeredLetter(char: 'I', elapsedMs: elapsedMs, letterDelayMs: 4.0 * 55.0),
                                StaggeredLetter(char: 'T', elapsedMs: elapsedMs, letterDelayMs: 5.0 * 55.0),
                                StaggeredLetter(char: 'S', elapsedMs: elapsedMs, letterDelayMs: 6.0 * 55.0),
                              ],
                            ),

                            // Gold Shimmer Layer overlay
                            if (goldOpacity > 0.0)
                              Opacity(
                                opacity: goldOpacity,
                                child: ShaderMask(
                                  shaderCallback: (bounds) {
                                    final startX = 2.0 - (2.4 * shimmerProgress);
                                    final endX = startX + 2.4;
                                    return LinearGradient(
                                      begin: Alignment(startX, 0.0),
                                      end: Alignment(endX, 0.0),
                                      colors: const [
                                        colorGold1,
                                        colorGold2,
                                        colorGold1,
                                        colorGold1,
                                        colorGold2,
                                        colorGold1,
                                      ],
                                      stops: const [0.0, 0.2, 0.38, 0.62, 0.80, 1.0],
                                    ).createShader(Rect.fromLTWH(0, 0, bounds.width, bounds.height));
                                  },
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: const [
                                      GoldLetter(char: 'D'),
                                      GoldLetter(char: 'U'),
                                      GoldLetter(char: 'E'),
                                      GoldLetter(char: 'B'),
                                      GoldLetter(char: 'I'),
                                      GoldLetter(char: 'T'),
                                      GoldLetter(char: 'S'),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                      // Underline
                      const SizedBox(height: 9),
                      Container(
                        width: underlineWidth,
                        height: 1,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              colorGold2,
                              Colors.transparent,
                            ],
                            stops: [0.0, 0.5, 1.0],
                          ),
                        ),
                      ),

                      // Tagline
                      const SizedBox(height: 15),
                      Opacity(
                        opacity: taglineOpacity,
                        child: Text(
                          'PERFECT SOUND',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            letterSpacing: 4.0,
                            color: colorMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class StaggeredLetter extends StatelessWidget {
  final String char;
  final double elapsedMs;
  final double letterDelayMs;

  const StaggeredLetter({
    super.key,
    required this.char,
    required this.elapsedMs,
    required this.letterDelayMs,
  });

  @override
  Widget build(BuildContext context) {
    final startMs = 2650.0 + letterDelayMs;

    double progress = 0.0;
    if (elapsedMs > startMs) {
      progress = ((elapsedMs - startMs) / 550.0).clamp(0.0, 1.0);
    }

    // Apply cubic-bezier(.2,.8,.2,1) using Cubic curve
    const curve = Cubic(0.2, 0.8, 0.2, 1.0);
    final easedProgress = curve.transform(progress);

    final opacity = easedProgress;
    final translateY = 16.0 * (1.0 - easedProgress);

    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(0, translateY),
        child: Text(
          char,
          style: GoogleFonts.spaceGrotesk(
            fontSize: 32,
            fontWeight: FontWeight.w600,
            color: const Color(0xFFF7F5F0),
            letterSpacing: 5,
          ),
        ),
      ),
    );
  }
}

class GoldLetter extends StatelessWidget {
  final String char;

  const GoldLetter({super.key, required this.char});

  @override
  Widget build(BuildContext context) {
    return Text(
      char,
      style: GoogleFonts.spaceGrotesk(
        fontSize: 32,
        fontWeight: FontWeight.w600,
        color: Colors.white, // ShaderMask masks color, but white ensures full opacity transfer
        letterSpacing: 5,
      ),
    );
  }
}

class TickPainter extends CustomPainter {
  final bool isLeft;
  final double opacity;

  TickPainter({required this.isLeft, required this.opacity});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFF3DFA8).withOpacity(opacity)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final shadowPaint = Paint()
      ..color = const Color(0xFFF3DFA8).withOpacity(0.5 * opacity)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final path = Path();
    if (isLeft) {
      // M2,2 V14
      path.moveTo(2.0 / 14 * size.width, 2.0 / 16 * size.height);
      path.lineTo(2.0 / 14 * size.width, 14.0 / 16 * size.height);
      // M2,8 H12
      path.moveTo(2.0 / 14 * size.width, 8.0 / 16 * size.height);
      path.lineTo(12.0 / 14 * size.width, 8.0 / 16 * size.height);
    } else {
      // M12,2 V14
      path.moveTo(12.0 / 14 * size.width, 2.0 / 16 * size.height);
      path.lineTo(12.0 / 14 * size.width, 14.0 / 16 * size.height);
      // M2,8 H12
      path.moveTo(2.0 / 14 * size.width, 8.0 / 16 * size.height);
      path.lineTo(12.0 / 14 * size.width, 8.0 / 16 * size.height);
    }

    // Draw paths with stroke style
    paint.style = PaintingStyle.stroke;
    shadowPaint.style = PaintingStyle.stroke;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant TickPainter oldDelegate) {
    return oldDelegate.isLeft != isLeft || oldDelegate.opacity != opacity;
  }
}

class WavePainter extends CustomPainter {
  final double elapsedMs;
  final double opacity;

  WavePainter({required this.elapsedMs, required this.opacity});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    paint.shader = const LinearGradient(
      colors: [
        Color(0xFF8FB0FF),
        Color(0xFFF3DFA8),
        Color(0xFF8FB0FF),
      ],
      stops: [0.0, 0.5, 1.0],
    ).createShader(rect);

    final path = Path();
    final base = size.height / 2;
    final w = size.width;
    const points = 70;
    const ampMax = 20.0;
    const duration = 2400.0;

    path.moveTo(0, base);

    for (int i = 0; i <= points; i++) {
      final x = (w / points) * i;
      final envelope = sin(pi * (x / w));
      final fadeIn = (elapsedMs / 500.0).clamp(0.0, 1.0);
      final fadeOut = elapsedMs > (duration - 500.0)
          ? ((duration - elapsedMs) / 500.0).clamp(0.0, 1.0)
          : 1.0;
      final amp = ampMax * envelope * fadeIn * fadeOut;
      final y = base + amp * sin((x * 0.05) - elapsedMs * 0.0065);
      path.lineTo(x, y);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant WavePainter oldDelegate) {
    return oldDelegate.elapsedMs != elapsedMs || oldDelegate.opacity != opacity;
  }
}
