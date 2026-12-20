import 'dart:async';
import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/intro_audio_service.dart';

// ══════════════════════════════════════════════════════════════════
//  DUEBITS Cinematic Splash — Exact Replica of V5 HTML
//  ══════════════════════════════════════════════════════════════════

class CinematicIntroScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const CinematicIntroScreen({super.key, required this.onComplete});

  @override
  State<CinematicIntroScreen> createState() => _CinematicIntroScreenState();
}

class _CinematicIntroScreenState extends State<CinematicIntroScreen> with TickerProviderStateMixin {
  late AnimationController _mainController;
  late List<_Node> _nodes;
  late List<_Edge> _edges;
  final List<_Signal> _signals = [];
  final List<_Ripple> _ripples = [];
  
  bool _showBrand = false;
  bool _animationFinished = false;

  bool _completing = false;

  @override
  void initState() {
    super.initState();
    
    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 11000), // Extended for brand dwell
    );

    _initSystem();

    _mainController.addListener(() {
      _updateSystem();
      final ms = _mainController.value * _mainController.duration!.inMilliseconds;
      
      // Brand fades in at 8.6s
      if (ms >= 8600 && !_showBrand) {
        setState(() => _showBrand = true);
      }
      
      // Button appears shortly after brand
      if (ms >= 9800 && !_animationFinished) {
        setState(() => _animationFinished = true);
      }
    });

    _mainController.forward();
    _playIntroAudio();
  }

  Future<void> _playIntroAudio() async {
    await IntroAudioService().play();
  }

  Future<void> _complete() async {
    if (_completing) return;
    _completing = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final totpEnabled = prefs.getBool('duebits-2fa-enabled') ?? false;
      final phoneEnabled = prefs.getBool('duebits-phone-unlock-enabled') ?? false;
      final hasLockScreen = totpEnabled || phoneEnabled;
      
      if (!hasLockScreen) {
        // If there's no authentication lock screen, fade out the audio immediately
        await IntroAudioService().fadeOut();
      } else {
        debugPrint('CinematicIntroScreen: Lock screen active, persisting audio playback.');
      }
    } catch (e) {
      debugPrint('Error evaluating lock screen settings for audio: $e');
      await IntroAudioService().stop();
    }
    widget.onComplete();
  }

  void _initSystem() {
    final random = math.Random();
    
    // We'll use a fixed seed for consistent layout across rebuilds during the session
    // but the original HTML uses random positions. 
    _nodes = List.generate(80, (i) {
      final angle = random.nextDouble() * math.pi * 2;
      // .42 of min screen dimension roughly 160-200 on typical desktop
      final dist = 80.0 + random.nextDouble() * 180.0; 
      
      return _Node(
        tx: math.cos(angle) * dist,
        ty: math.sin(angle) * dist,
        // Start near center with slight offset
        x: (random.nextDouble() - 0.5) * 4,
        y: (random.nextDouble() - 0.5) * 4,
        hue: 220 + random.nextDouble() * 80,
        baseR: 0.8 + random.nextDouble() * 2.2,
        pulse: random.nextDouble() * math.pi * 2,
        pulseV: 0.01 + random.nextDouble() * 0.03,
      );
    });

    _edges = [];
    for (int i = 0; i < _nodes.length; i++) {
      for (int j = i + 1; j < _nodes.length; j++) {
        final dx = _nodes[i].tx - _nodes[j].tx;
        final dy = _nodes[i].ty - _nodes[j].ty;
        final d = math.sqrt(dx * dx + dy * dy);
        // Connect nearby nodes
        if (d < 150) {
          _edges.add(_Edge(a: i, b: j, d: d));
        }
      }
    }
  }

  void _updateSystem() {
    final ms = _mainController.value * _mainController.duration!.inMilliseconds;
    final random = math.Random();

    for (var n in _nodes) {
      n.pulse += n.pulseV;
    }

    // Signals spawn in net/pulse phases
    if (ms >= 3200 && ms < 7200) {
      if (random.nextDouble() < 0.06 && _edges.isNotEmpty) {
        final edge = _edges[random.nextInt(_edges.length)];
        _signals.add(_Signal(
          edge: edge,
          speed: 0.012 + random.nextDouble() * 0.018,
          rev: random.nextBool(),
        ));
      }
    }

    // Ripples in pulse phase
    if (ms >= 5500 && ms < 7200) {
      if (random.nextDouble() < 0.02) {
        _ripples.add(_Ripple(max: 400.0));
      }
    }

    _signals.removeWhere((s) {
      s.t += s.speed;
      return s.t > 1.0;
    });
    
    _ripples.removeWhere((r) {
      r.r += 2.2;
      return r.r > r.max;
    });

    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _mainController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Background Canvas ──
          Positioned.fill(
            child: CustomPaint(
              painter: _SplashPainter(
                ms: _mainController.value * _mainController.duration!.inMilliseconds,
                nodes: _nodes,
                edges: _edges,
                signals: _signals,
                ripples: _ripples,
              ),
            ),
          ),

          // ── Vignette ──
          const Positioned.fill(
            child: IgnorePointer(
              ignoring: true,
              child: _VignetteOverlay(),
            ),
          ),

          // ── Brand Overlay ──
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _BrandRevealOverlay(show: _showBrand),
                const SizedBox(height: 60),
                _GetStartedButton(
                  show: _animationFinished,
                  onPressed: _complete,
                ),
              ],
            ),
          ),

          // ── Grain (Topmost) ──
          const Positioned.fill(
            child: IgnorePointer(
              ignoring: true,
              child: _GrainOverlay(),
            ),
          ),

          // ── Skip ──
          Positioned(
            top: 40,
            right: 40,
            child: TextButton(
              onPressed: _complete,
              child: Text(
                'SKIP SEQUENCE',
                style: GoogleFonts.montserrat(
                  color: Colors.white10,
                  fontSize: 10,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Models ──

class _Node {
  double x = 0, y = 0;
  final double tx, ty;
  final double hue;
  final double baseR;
  double pulse;
  final double pulseV;
  double a = 0;
  double r = 0;

  _Node({
    required this.tx,
    required this.ty,
    required this.x,
    required this.y,
    required this.hue,
    required this.baseR,
    required this.pulse,
    required this.pulseV,
  });
}

class _Edge {
  final int a, b;
  final double d;
  _Edge({required this.a, required this.b, required this.d});
}

class _Signal {
  final _Edge edge;
  double t = 0;
  final double speed;
  final bool rev;
  _Signal({required this.edge, required this.speed, required this.rev});
}

class _Ripple {
  double r = 0;
  final double max;
  _Ripple({required this.max});
}

// ── Painter ──

class _SplashPainter extends CustomPainter {
  final double ms;
  final List<_Node> nodes;
  final List<_Edge> edges;
  final List<_Signal> signals;
  final List<_Ripple> ripples;

  _SplashPainter({
    required this.ms,
    required this.nodes,
    required this.edges,
    required this.signals,
    required this.ripples,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    int phase;
    if (ms < 1000) {
      phase = 0;
    } else if (ms < 3200) phase = 1;
    else if (ms < 5500) phase = 2;
    else if (ms < 7200) phase = 3;
    else if (ms < 8600) phase = 4;
    else phase = 5;

    // BG Fill
    final bgAlpha = (math.min(ms / 800, 0.95) * 255).toInt();
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = Color.fromARGB(bgAlpha, 4, 3, 8),
    );

    // Bloom
    if (phase >= 2) {
      final bloomA = math.min((ms - 3200) / 800, 0.12);
      if (bloomA > 0) {
        final rect = Rect.fromLTWH(0, 0, size.width, size.height);
        canvas.drawRect(
          rect,
          Paint()
            ..shader = ui.Gradient.radial(
              Offset(cx, cy),
              math.min(size.width, size.height) * 0.45,
              [Color.fromRGBO(140, 120, 255, bloomA), Colors.transparent],
              [0.0, 1.0],
            ),
        );
      }
    }

    // Seed Spark
    if (phase == 0) {
      final p = ms / 1000;
      canvas.drawCircle(
        Offset(cx, cy), 
        10 * p, 
        Paint()..shader = ui.Gradient.radial(
          Offset(cx, cy), 
          6 * p, 
          [Color.fromRGBO(200, 190, 255, p * 0.8), Colors.transparent],
        ),
      );
      canvas.drawCircle(Offset(cx, cy), 2 * p, Paint()..color = Colors.white.withOpacity(p));
    }

    // Update Node Physics for Phase
    for (var n in nodes) {
      if (phase == 1) {
        final p = math.min((ms - 1000) / 2200, 1.0);
        final ease = p < 0.5 ? 2 * p * p : 1 - math.pow(-2 * p + 2, 2) / 2;
        final jitter = (math.Random().nextDouble() - 0.5) * (1 - p) * 2;
        n.x = cx + n.tx * ease + jitter;
        n.y = cy + n.ty * ease + jitter;
        n.a = p * 0.85;
        n.r = n.baseR;
      } else if (phase == 2 || phase == 3) {
        n.x = cx + n.tx + math.sin(n.pulse * 1.2) * 2.5;
        n.y = cy + n.ty + math.cos(n.pulse * 0.9) * 2.5;
        n.a = 0.85;
        n.r = n.baseR;
      } else if (phase == 4) {
        final implodeT = math.min((ms - 7200) / 1400, 1.0);
        final ease = implodeT * implodeT;
        final startX = cx + n.tx;
        final startY = cy + n.ty;
        n.x = startX + (cx - startX) * ease;
        n.y = startY + (cy - startY) * ease;
        n.a = (1.0 - implodeT) * 0.9;
        n.r = n.baseR * (1.0 - implodeT * 0.7);
      }
    }

    // Draw Edges & Signals
    if (phase >= 2 && phase < 5) {
      final edgeAlphaBase = phase == 2 ? math.min((ms - 3200) / 800, 0.6) : 0.6;
      for (var e in edges) {
        final na = nodes[e.a];
        final nb = nodes[e.b];
        final proximity = (1.0 - (e.d / 150.0)).clamp(0.0, 1.0);
        
        canvas.drawLine(
          Offset(na.x, na.y),
          Offset(nb.x, nb.y),
          Paint()
            ..color = Color.fromRGBO(140, 120, 255, proximity * 0.18 * edgeAlphaBase)
            ..strokeWidth = proximity * 0.7,
        );
      }

      for (var s in signals) {
        final na = nodes[s.edge.a];
        final nb = nodes[s.edge.b];
        final px = s.rev ? nb.x + (na.x - nb.x) * s.t : na.x + (nb.x - na.x) * s.t;
        final py = s.rev ? nb.y + (na.y - nb.y) * s.t : na.y + (nb.y - na.y) * s.t;
        final fade = math.sin(s.t * math.pi);
        canvas.drawCircle(Offset(px, py), 6, Paint()..color = Color.fromRGBO(160, 140, 255, fade * 0.2));
        canvas.drawCircle(Offset(px, py), 2.5, Paint()..color = Color.fromRGBO(200, 190, 255, fade * 0.85));
      }
    }

    // Draw Nodes
    if (phase >= 1 && phase < 5) {
      for (var n in nodes) {
        final flicker = 0.8 + 0.2 * math.sin(n.pulse);
        final color = HSVColor.fromAHSV(1.0, n.hue, 0.8, 0.85).toColor();
        
        // Glow
        canvas.drawCircle(
          Offset(n.x, n.y),
          n.r * 6,
          Paint()
            ..shader = ui.Gradient.radial(
              Offset(n.x, n.y),
              n.r * 6,
              [color.withOpacity(n.a * 0.3 * flicker), Colors.transparent],
            ),
        );
        // Core
        canvas.drawCircle(Offset(n.x, n.y), n.r, Paint()..color = color.withOpacity(n.a * flicker));
      }
    }

    // Ripples
    if (phase == 3) {
      for (var rp in ripples) {
        final p = rp.r / rp.max;
        final alpha = (1.0 - p) * 0.5;
        canvas.drawCircle(
          Offset(cx, cy),
          rp.r,
          Paint()
            ..color = Color.fromRGBO(180, 160, 255, alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5 * (1.0 - p),
        );
      }
    }

    // Implode Flash
    if (phase == 4) {
      final implodeT = math.min((ms - 7200) / 1400, 1.0);
      if (implodeT > 0.85) {
        final fl = (implodeT - 0.85) / 0.15;
        canvas.drawRect(
          Rect.fromLTWH(0, 0, size.width, size.height),
          Paint()..color = Color.fromRGBO(220, 210, 255, fl * 0.4),
        );
      }
    }

    // Bang Echo
    if (phase == 1 && ms < 1400) {
      final p = 1.0 - (ms - 1000) / 400;
      canvas.drawCircle(
        Offset(cx, cy),
        30 * p,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(cx, cy),
            30 * p,
            [Colors.white.withOpacity(p * 0.6), Colors.transparent],
          ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ── UI Components ──

class _BrandRevealOverlay extends StatelessWidget {
  final bool show;
  const _BrandRevealOverlay({required this.show});

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 1800),
      opacity: show ? 1.0 : 0.0,
      curve: Curves.easeOut,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Responsive font sizing mirroring HTML's clamp
          final screenWidth = MediaQuery.of(context).size.width;
          final fontSize = (screenWidth * 0.12).clamp(56.0, 108.0);
          
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ShimmerText(
                text: 'DUEBITS',
                style: GoogleFonts.montserrat(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w100,
                  letterSpacing: fontSize * 0.55,
                  color: Colors.white,
                  shadows: [
                    const Shadow(color: Color.fromRGBO(255, 255, 255, 0.22), blurRadius: 80),
                    const Shadow(color: Color.fromRGBO(180, 160, 255, 0.12), blurRadius: 160),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _DelayedSubtext(show: show),
            ],
          );
        },
      ),
    );
  }
}

class _ShimmerText extends StatefulWidget {
  final String text;
  final TextStyle style;
  const _ShimmerText({required this.text, required this.style});

  @override
  State<_ShimmerText> createState() => _ShimmerTextState();
}

class _ShimmerTextState extends State<_ShimmerText> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: const [
                Colors.transparent,
                Colors.transparent,
                Colors.white38,
                Colors.transparent,
                Colors.transparent,
              ],
              stops: [
                0.0,
                (_controller.value * 1.5) - 0.4,
                (_controller.value * 1.5) - 0.25,
                (_controller.value * 1.5) - 0.1,
                1.0,
              ],
            ).createShader(bounds);
          },
          blendMode: BlendMode.srcATop,
          child: Text(widget.text, style: widget.style, textAlign: TextAlign.center),
        );
      },
    );
  }
}

class _DelayedSubtext extends StatelessWidget {
  final bool show;
  const _DelayedSubtext({required this.show});

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 2000),
      opacity: show ? 0.42 : 0.0,
      curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
      child: Text(
        'WELCOME TO AI-POWERED LEARNING',
        style: GoogleFonts.montserrat(
          fontSize: 12,
          fontWeight: FontWeight.w200,
          letterSpacing: 12 * 0.68,
          color: Colors.white,
          shadows: [
            Shadow(color: const Color(0xFFC8BEFF).withOpacity(0.15), blurRadius: 30),
          ],
        ),
      ),
    );
  }
}

class _VignetteOverlay extends StatelessWidget {
  const _VignetteOverlay();
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.center,
          radius: 1.2,
          colors: [
            Colors.transparent,
            Colors.black.withOpacity(0.88),
          ],
          stops: const [0.25, 1.0],
        ),
      ),
    );
  }
}

class _GrainOverlay extends StatefulWidget {
  const _GrainOverlay();
  @override
  State<_GrainOverlay> createState() => _GrainOverlayState();
}

class _GrainOverlayState extends State<_GrainOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 100))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(painter: _GrainPainter());
      },
    );
  }
}

class _GrainPainter extends CustomPainter {
  final math.Random _random = math.Random();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.028)
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.square;
    
    final points = List.generate(2500, (i) => Offset(
      _random.nextDouble() * size.width,
      _random.nextDouble() * size.height,
    ));
    
    canvas.drawPoints(ui.PointMode.points, points, paint);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _GetStartedButton extends StatefulWidget {
  final bool show;
  final VoidCallback onPressed;
  const _GetStartedButton({required this.show, required this.onPressed});

  @override
  State<_GetStartedButton> createState() => _GetStartedButtonState();
}

class _GetStartedButtonState extends State<_GetStartedButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 1200),
      opacity: widget.show ? 1.0 : 0.0,
      curve: Curves.easeIn,
      child: IgnorePointer(
        ignoring: !widget.show,
        child: MouseRegion(
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: widget.onPressed,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
              decoration: BoxDecoration(
                color: _isHovered ? Colors.white.withOpacity(0.05) : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
                border: Border.all(
                  color: _isHovered ? Colors.white : Colors.white24,
                  width: 0.8,
                ),
                boxShadow: _isHovered ? [
                  BoxShadow(
                    color: Colors.white.withOpacity(0.1),
                    blurRadius: 20,
                    spreadRadius: 1,
                  )
                ] : [],
              ),
              child: Text(
                'GET STARTED',
                style: GoogleFonts.montserrat(
                  color: _isHovered ? Colors.white : Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 4,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
