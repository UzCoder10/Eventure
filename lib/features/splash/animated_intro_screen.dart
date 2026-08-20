import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// AnimatedIntroScreen — cold-boot 2D anime launchpad.
///
/// Clean, hardware-accelerated spring entrance:
///   • Logo:  opacity 0→1, scale 0.85→1.05 via easeOutBack in 1200ms
///   • Text:  opacity 0→1, translateY +14→0 staggered 200ms after logo
///   • Hold for 2000ms total, then fade-navigate forward.
///
/// Design principle: no glow, no neon, no vectors — just sharp cinematic
/// rendering on the Midnight Navy canvas.
class AnimatedIntroScreen extends StatefulWidget {
  const AnimatedIntroScreen({super.key});

  @override
  State<AnimatedIntroScreen> createState() => _AnimatedIntroScreenState();
}

class _AnimatedIntroScreenState extends State<AnimatedIntroScreen>
    with TickerProviderStateMixin {
  // ── Logo controller: scale + opacity ─────────────────────────────────────
  late final AnimationController _logoCtrl;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;

  // ── Text controller: opacity + slide ─────────────────────────────────────
  late final AnimationController _textCtrl;
  late final Animation<double> _textOpacity;
  late final Animation<double> _textSlide;

  @override
  void initState() {
    super.initState();

    // Logo — 1200 ms, easeOutBack for the organic spring pop
    _logoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _logoScale = Tween<double>(begin: 0.85, end: 1.05).animate(
      CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOutBack),
    );

    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoCtrl,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    // Text — 800 ms, starts 300 ms after logo begins (stagger)
    _textCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textCtrl, curve: Curves.easeOut),
    );

    _textSlide = Tween<double>(begin: 14.0, end: 0.0).animate(
      CurvedAnimation(parent: _textCtrl, curve: Curves.easeOutCubic),
    );

    // Fire logo immediately, text after 300 ms stagger
    _logoCtrl.forward();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _textCtrl.forward();
    });

    // Navigate after 2000 ms — GoRouter redirect resolves correct destination
    Future.delayed(const Duration(milliseconds: 2000), _navigateForward);
  }

  void _navigateForward() {
    if (!mounted) return;
    context.go('/explore');
  }

  @override
  void dispose() {
    _logoCtrl.dispose();
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0F1D), // Midnight Navy
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Logo ───────────────────────────────────────────────────────
            AnimatedBuilder(
              animation: _logoCtrl,
              builder: (_, child) => Opacity(
                opacity: _logoOpacity.value,
                child: Transform.scale(
                  scale: _logoScale.value,
                  child: SizedBox(
                    width: 108,
                    height: 108,
                    child: Image.asset(
                      'assets/images/app_logo.png',
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),

            // ── Wordmark + tagline ─────────────────────────────────────────
            AnimatedBuilder(
              animation: _textCtrl,
              builder: (_, child) => Opacity(
                opacity: _textOpacity.value,
                child: Transform.translate(
                  offset: Offset(0, _textSlide.value),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Primary wordmark
                      const Text(
                        'Eventure',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: Colors.white,
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Thin accent divider — 1 px, clean, no neon
                      Container(
                        width: 40,
                        height: 1,
                        color: Colors.white24,
                      ),

                      const SizedBox(height: 10),

                      // Tagline
                      const Text(
                        'DISCOVER  ·  CONNECT  ·  GROW',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 3.0,
                          color: Colors.white38,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
