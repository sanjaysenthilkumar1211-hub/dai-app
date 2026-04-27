import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/avatar_provider.dart';
import 'avatar_state.dart';

/// A futuristic neural Brain Avatar that visually reacts to the fused
/// [AvatarState].
///
/// Visual layers (bottom → top):
///   1. Glow aura (radial gradient, animated colour + size)
///   2. Brain avatar icon (breathing scale animation)
///   3. Stress overlay ring (visible in high/overload states)
///
/// Animation controllers (all disposed in [dispose]):
///   • Breathing — continuous scale oscillation
///   • Glow      — colour & radius pulsation
///   • Shake     — horizontal jitter (high + overload)
///   • Flicker   — opacity flicker (overload only)
class BrainAvatar extends StatefulWidget {
  final double size;
  const BrainAvatar({super.key, this.size = 200});

  @override
  State<BrainAvatar> createState() => _BrainAvatarState();
}

class _BrainAvatarState extends State<BrainAvatar>
    with TickerProviderStateMixin {
  // ── Controllers ────────────────────────────────────────────────
  late AnimationController _breathingCtrl;
  late AnimationController _glowCtrl;
  late AnimationController _shakeCtrl;
  late AnimationController _flickerCtrl;

  // ── Derived animations ─────────────────────────────────────────
  late Animation<double> _breathingAnim;
  late Animation<double> _glowAnim;
  late Animation<double> _shakeAnim;
  late Animation<double> _flickerAnim;

  AvatarState? _lastState;

  @override
  void initState() {
    super.initState();
    _initControllers();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = context.read<AvatarProvider>().avatarState;
    if (_lastState != state) {
      _applyState(state);
    }
  }

  // ── Controller Initialisation ─────────────────────────────────

  void _initControllers() {
    // Breathing (default 4s)
    _breathingCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    );
    _breathingAnim = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _breathingCtrl, curve: Curves.easeInOut),
    );
    _breathingCtrl.repeat(reverse: true);

    // Glow pulsation
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );
    _glowAnim = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut),
    );
    _glowCtrl.repeat(reverse: true);

    // Shake
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
    );
    _shakeAnim = Tween<double>(begin: -2.5, end: 2.5).animate(
      CurvedAnimation(parent: _shakeCtrl, curve: Curves.easeInOut),
    );

    // Flicker
    _flickerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _flickerAnim = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _flickerCtrl, curve: Curves.easeInOut),
    );
  }

  // ── State Application ─────────────────────────────────────────

  void _applyState(AvatarState state) {
    _lastState = state;

    // Breathing speed
    _breathingCtrl.duration =
        Duration(milliseconds: state.breathingDurationMs);
    if (!_breathingCtrl.isAnimating) {
      _breathingCtrl.repeat(reverse: true);
    }

    // Glow speed (slightly faster than breathing)
    _glowCtrl.duration =
        Duration(milliseconds: (state.breathingDurationMs * 0.8).toInt());
    if (!_glowCtrl.isAnimating) {
      _glowCtrl.repeat(reverse: true);
    }

    // Shake
    if (state.shouldShake) {
      if (!_shakeCtrl.isAnimating) {
        _shakeCtrl.repeat(reverse: true);
      }
    } else {
      _shakeCtrl.stop();
      _shakeCtrl.reset();
    }

    // Flicker
    if (state.shouldFlicker) {
      if (!_flickerCtrl.isAnimating) {
        _flickerCtrl.repeat(reverse: true);
      }
    } else {
      _flickerCtrl.stop();
      _flickerCtrl.value = 1.0;
    }
  }

  // ── Dispose ────────────────────────────────────────────────────

  @override
  void dispose() {
    _breathingCtrl.dispose();
    _glowCtrl.dispose();
    _shakeCtrl.dispose();
    _flickerCtrl.dispose();
    super.dispose();
  }

  // ── Build ──────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Consumer<AvatarProvider>(
      builder: (context, provider, _) {
        final state = provider.avatarState;

        // Sync animations when state changes.
        if (_lastState != state) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _applyState(state);
          });
        }

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 600),
          child: _buildAvatar(state, provider),
        );
      },
    );
  }

  Widget _buildAvatar(AvatarState state, AvatarProvider provider) {
    final size = widget.size;

    return SizedBox(
      key: ValueKey(state),
      width: size + 60,
      height: size + 80,
      child: AnimatedBuilder(
        listenable: Listenable.merge(
            [_breathingAnim, _glowAnim, _shakeAnim, _flickerAnim]),
        builder: (context, child) {
          final shakeOffset =
              state.shouldShake ? _shakeAnim.value : 0.0;
          final flickerOpacity =
              state.shouldFlicker ? _flickerAnim.value : 1.0;

          return Opacity(
            opacity: flickerOpacity,
            child: Transform.translate(
              offset: Offset(shakeOffset, 0),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // ── Layer 1: Glow Aura ──────────────────
                  _GlowAura(
                    color: state.glowColor,
                    auraColor: state.auraColor,
                    spread: state.glowSpread * _glowAnim.value,
                    size: size,
                    breathScale: _breathingAnim.value,
                  ),

                  // ── Layer 2: Brain Icon ─────────────────
                  Transform.scale(
                    scale: _breathingAnim.value,
                    child: _BrainIcon(
                      size: size * 0.55,
                      color: state.glowColor,
                    ),
                  ),

                  // ── Layer 3: Stress Overlay ─────────────
                  if (state.showStressOverlay)
                    _StressOverlay(
                      size: size * 0.7,
                      color: state.glowColor,
                      intensity: state == AvatarState.overloadCritical
                          ? 1.0
                          : 0.5,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════
// Private sub-widgets
// ═════════════════════════════════════════════════════════════════════

class _GlowAura extends StatelessWidget {
  final Color color;
  final Color auraColor;
  final double spread;
  final double size;
  final double breathScale;

  const _GlowAura({
    required this.color,
    required this.auraColor,
    required this.spread,
    required this.size,
    required this.breathScale,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: breathScale,
      child: Container(
        width: size + spread * 2,
        height: size + spread * 2,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.35),
              auraColor.withValues(alpha: 0.12),
              Colors.transparent,
            ],
            stops: const [0.2, 0.6, 1.0],
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.30),
              blurRadius: spread * 1.5,
              spreadRadius: spread * 0.3,
            ),
            BoxShadow(
              color: auraColor.withValues(alpha: 0.10),
              blurRadius: spread * 2.5,
              spreadRadius: spread * 0.5,
            ),
          ],
        ),
      ),
    );
  }
}

class _BrainIcon extends StatelessWidget {
  final double size;
  final Color color;

  const _BrainIcon({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.black.withValues(alpha: 0.3),
        border: Border.all(
          color: color.withValues(alpha: 0.4),
          width: 2,
        ),
      ),
      child: Center(
        child: ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color, color.withValues(alpha: 0.6)],
          ).createShader(bounds),
          blendMode: BlendMode.srcIn,
          child: Icon(
            Icons.psychology_rounded,
            size: size * 0.6,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _StressOverlay extends StatelessWidget {
  final double size;
  final Color color;
  final double intensity;

  const _StressOverlay({
    required this.size,
    required this.color,
    required this.intensity,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _StressRingPainter(
        color: color,
        intensity: intensity,
      ),
    );
  }
}

class _StressRingPainter extends CustomPainter {
  final Color color;
  final double intensity;

  _StressRingPainter({required this.color, required this.intensity});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Segmented arcs to simulate digital stress lines
    final paint = Paint()
      ..color = color.withValues(alpha: 0.3 * intensity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    const segments = 8;
    const gap = 0.15; // gap between segments in radians
    const segmentAngle = (2 * math.pi / segments) - gap;

    for (int i = 0; i < segments; i++) {
      final startAngle = (i * 2 * math.pi / segments) + gap / 2;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        segmentAngle,
        false,
        paint,
      );
    }

    // Inner haze ring
    if (intensity > 0.7) {
      final hazePaint = Paint()
        ..color = color.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

      canvas.drawCircle(center, radius * 0.85, hazePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _StressRingPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.intensity != intensity;
}

// ── AnimatedBuilder helper (merges multiple listenables) ────────
class AnimatedBuilder extends AnimatedWidget {
  final Widget Function(BuildContext context, Widget? child) builder;
  final Widget? child;

  const AnimatedBuilder({
    super.key,
    required super.listenable,
    required this.builder,
    this.child,
  });

  @override
  Widget build(BuildContext context) => builder(context, child);
}
