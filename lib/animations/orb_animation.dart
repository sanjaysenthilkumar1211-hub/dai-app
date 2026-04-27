import 'package:flutter/material.dart';
import '../theme/neural_theme.dart';

/// Layer 2 – Core DAI Orb.
///
/// Three independent [AnimationController]s drive:
///   1. **Breathing scale** (0.97 → 1.02, 4 s, easeInOut, reverse).
///   2. **Glow opacity** (pulses faster at high risk).
///   3. **Halo blur radius** (grows with risk intensity).
///
/// The widget reads [riskLevel] and [riskIntensity] props and smoothly
/// transitions glow colour via [ColorTween] (500 ms).
class NeuralOrb extends StatefulWidget {
  /// "healthy", "moderate", or "high".
  final String riskLevel;

  /// 0‑1 derived intensity (drives halo radius).
  final double riskIntensity;

  /// Current DAI score displayed inside the orb.
  final double daiScore;

  /// Orb diameter.
  final double size;

  const NeuralOrb({
    super.key,
    this.riskLevel = 'healthy',
    this.riskIntensity = 0.2,
    this.daiScore = 0,
    this.size = 180,
  });

  @override
  State<NeuralOrb> createState() => _NeuralOrbState();
}

class _NeuralOrbState extends State<NeuralOrb>
    with TickerProviderStateMixin {
  // ── Controller 1 — breathing scale ────────────────────────────
  late final AnimationController _scaleCtrl;
  late final Animation<double> _scaleAnim;

  // ── Controller 2 — glow opacity ───────────────────────────────
  late final AnimationController _glowCtrl;
  late final Animation<double> _glowAnim;

  // ── Controller 3 — halo blur radius ───────────────────────────
  late final AnimationController _haloCtrl;
  late final Animation<double> _haloAnim;

  // ── Colour transition ─────────────────────────────────────────
  Color _currentGlow = NeuralTheme.cyan;
  Color _targetGlow  = NeuralTheme.cyan;

  @override
  void initState() {
    super.initState();

    // 1. Breathing
    _scaleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _scaleAnim = Tween<double>(begin: 0.97, end: 1.02).animate(
      CurvedAnimation(parent: _scaleCtrl, curve: Curves.easeInOut),
    );

    // 2. Glow opacity (starts calm — 3 s)
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat(reverse: true);

    _glowAnim = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut),
    );

    // 3. Halo radius
    _haloCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat(reverse: true);

    _haloAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _haloCtrl, curve: Curves.easeInOut),
    );

    _applyRiskDynamics();
  }

  @override
  void didUpdateWidget(covariant NeuralOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.riskLevel != widget.riskLevel ||
        oldWidget.riskIntensity != widget.riskIntensity) {
      _applyRiskDynamics();
    }
  }

  /// Adjust controllers & target glow colour based on current risk.
  void _applyRiskDynamics() {
    _targetGlow = NeuralTheme.riskColor(widget.riskLevel);

    // Higher risk → faster glow pulse.
    final glowMs = widget.riskLevel == 'high'
        ? 800
        : widget.riskLevel == 'moderate'
            ? 1800
            : 3000;

    if (_glowCtrl.duration?.inMilliseconds != glowMs) {
      _glowCtrl.duration = Duration(milliseconds: glowMs);
      if (_glowCtrl.isAnimating) {
        _glowCtrl
          ..stop()
          ..repeat(reverse: true);
      }
    }
  }

  @override
  void dispose() {
    _scaleCtrl.dispose();
    _glowCtrl.dispose();
    _haloCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final half = widget.size / 2;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: Listenable.merge([_scaleCtrl, _glowCtrl, _haloCtrl]),
        builder: (context, child) {
          // Smooth colour transition (500 ms via TweenAnimationBuilder).
          return TweenAnimationBuilder<Color?>(
            tween: ColorTween(begin: _currentGlow, end: _targetGlow),
            duration: const Duration(milliseconds: 500),
            onEnd: () => _currentGlow = _targetGlow,
            builder: (context, glowColor, _) {
              final color = glowColor ?? NeuralTheme.cyan;

              // Halo radius scales with risk intensity.
              final maxHaloBlur = 30.0 + 50.0 * widget.riskIntensity;
              final haloBlur = maxHaloBlur * _haloAnim.value;

              return Transform.scale(
                scale: _scaleAnim.value,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        color.withValues(alpha: 0.35 * _glowAnim.value),
                        color.withValues(alpha: 0.10),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                    boxShadow: [
                      // Outer halo
                      BoxShadow(
                        color: color.withValues(
                          alpha: 0.25 * _glowAnim.value,
                        ),
                        blurRadius: haloBlur,
                        spreadRadius: haloBlur * 0.3,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Container(
                      width: half,
                      height: half,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color.withValues(alpha: 0.12),
                        border: Border.all(
                          color: color.withValues(alpha: 0.4),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: color.withValues(alpha: 0.3),
                            blurRadius: 24,
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        widget.daiScore.toStringAsFixed(0),
                        style: TextStyle(
                          fontSize: half * 0.38,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: color.withValues(alpha: 0.8),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
