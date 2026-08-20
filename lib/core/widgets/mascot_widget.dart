import 'package:flutter/material.dart';

// ─── State Enum ──────────────────────────────────────────────────────────────
enum MascotState { idle, waving, thinking, success, greeting }

// ─── MascotWidget ─────────────────────────────────────────────────────────────
/// Animated AI Mascot using the app logo as base with state-driven overlays.
/// Transitions smoothly between [MascotState] values via AnimatedSwitcher.
class MascotWidget extends StatefulWidget {
  final MascotState state;
  final double size;

  const MascotWidget({
    super.key,
    this.state = MascotState.idle,
    this.size = 80,
  });

  @override
  State<MascotWidget> createState() => _MascotWidgetState();
}

class _MascotWidgetState extends State<MascotWidget>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _waveController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _waveAnimation;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _waveAnimation = Tween<double>(begin: -0.3, end: 0.3).animate(
      CurvedAnimation(parent: _waveController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: _buildState(context, colorScheme),
    );
  }

  Widget _buildState(BuildContext context, ColorScheme colorScheme) {
    switch (widget.state) {
      case MascotState.idle:
        return _idle(colorScheme);
      case MascotState.waving:
        return _waving(colorScheme);
      case MascotState.thinking:
        return _thinking(colorScheme);
      case MascotState.success:
        return _success(colorScheme);
      case MascotState.greeting:
        return _greeting(colorScheme, context);
    }
  }

  // ── Idle: gentle pulse scale ──────────────────────────────────────────────
  Widget _idle(ColorScheme cs) {
    return ScaleTransition(
      key: const ValueKey('idle'),
      scale: _pulseAnimation,
      child: _baseAvatar(cs),
    );
  }

  // ── Waving: logo + rotating hand icon ─────────────────────────────────────
  Widget _waving(ColorScheme cs) {
    return Stack(
      key: const ValueKey('waving'),
      clipBehavior: Clip.none,
      children: [
        _baseAvatar(cs),
        Positioned(
          right: -6,
          top: -6,
          child: RotationTransition(
            turns: _waveAnimation,
            child: Icon(
              Icons.waving_hand_rounded,
              color: Colors.amber,
              size: widget.size * 0.38,
            ),
          ),
        ),
      ],
    );
  }

  // ── Thinking: logo + 3-dot shimmer bubble ─────────────────────────────────
  Widget _thinking(ColorScheme cs) {
    return Column(
      key: const ValueKey('thinking'),
      mainAxisSize: MainAxisSize.min,
      children: [
        _baseAvatar(cs),
        const SizedBox(height: 8),
        _ThinkingDots(color: cs.primary),
      ],
    );
  }

  // ── Success: logo + green check badge ─────────────────────────────────────
  Widget _success(ColorScheme cs) {
    return Stack(
      key: const ValueKey('success'),
      clipBehavior: Clip.none,
      children: [
        _baseAvatar(cs),
        Positioned(
          right: -4,
          bottom: -4,
          child: Container(
            width: widget.size * 0.38,
            height: widget.size * 0.38,
            decoration: BoxDecoration(
              color: Colors.green.shade500,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: widget.size * 0.22,
            ),
          ),
        ),
      ],
    );
  }

  // ── Greeting: logo + speech bubble text ───────────────────────────────────
  Widget _greeting(ColorScheme cs, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      key: const ValueKey('greeting'),
      mainAxisSize: MainAxisSize.min,
      children: [
        _baseAvatar(cs),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isDark ? cs.primary.withAlpha(30) : cs.primary.withAlpha(20),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cs.primary.withAlpha(60)),
          ),
          child: Text(
            'Salom! Men Eventure AI! 👋',
            style: TextStyle(
              color: cs.primary,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  // ── Base Avatar ───────────────────────────────────────────────────────────
  Widget _baseAvatar(ColorScheme cs) {
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [cs.primary.withAlpha(30), cs.primary.withAlpha(10)],
        ),
        border: Border.all(color: cs.primary.withAlpha(60), width: 2),
        boxShadow: [
          BoxShadow(
            color: cs.primary.withAlpha(40),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/app_logo.png',
          width: widget.size,
          height: widget.size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Icon(
            Icons.smart_toy_rounded,
            color: cs.primary,
            size: widget.size * 0.55,
          ),
        ),
      ),
    );
  }
}

// ─── 3-Dot Thinking Indicator ─────────────────────────────────────────────────
class _ThinkingDots extends StatefulWidget {
  final Color color;
  const _ThinkingDots({required this.color});

  @override
  State<_ThinkingDots> createState() => _ThinkingDotsState();
}

class _ThinkingDotsState extends State<_ThinkingDots>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final delay = i / 3;
            final phase = (_ctrl.value - delay).clamp(0.0, 1.0);
            final opacity =
                (0.3 + 0.7 * (phase < 0.5 ? phase * 2 : (1 - phase) * 2)).clamp(
                  0.0,
                  1.0,
                );
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withAlpha((opacity * 255).round()),
              ),
            );
          }),
        );
      },
    );
  }
}
