import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ═══════════════════════════════════════════════════════════════════════════
// Layer 4 – Micro Interactions
// ═══════════════════════════════════════════════════════════════════════════

// ─────────────────────────────────────────────────────────────────────────
// A) Neural Button – scale‑down 0.96 on tap, 120 ms, haptic feedback
// ─────────────────────────────────────────────────────────────────────────

/// Wraps any [child] with a scale‑down press effect and optional haptic.
class NeuralButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool enableHaptic;

  const NeuralButton({
    super.key,
    required this.child,
    this.onTap,
    this.enableHaptic = true,
  });

  @override
  State<NeuralButton> createState() => _NeuralButtonState();
}

class _NeuralButtonState extends State<NeuralButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    _ctrl.forward();
    if (widget.enableHaptic) {
      HapticFeedback.lightImpact();
    }
  }

  void _onTapUp(TapUpDetails _) {
    _ctrl.reverse();
    widget.onTap?.call();
  }

  void _onTapCancel() => _ctrl.reverse();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedBuilder(
        animation: _scale,
        builder: (context, child) {
          return Transform.scale(scale: _scale.value, child: child);
        },
        child: widget.child,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// B) Neural Page Route – fade + slide‑up, 350 ms, easeInOutCubic
// ─────────────────────────────────────────────────────────────────────────

/// Drop‑in replacement for `MaterialPageRoute` with a neural transition.
class NeuralPageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  NeuralPageRoute({required this.page})
      : super(
          pageBuilder: (_, __, ___) => page,
          transitionDuration: const Duration(milliseconds: 350),
          reverseTransitionDuration: const Duration(milliseconds: 350),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOutCubic,
            );

            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.06),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
}

// ─────────────────────────────────────────────────────────────────────────
// C) Smooth Color‑Changing Container
// ─────────────────────────────────────────────────────────────────────────

/// Wraps content in an [AnimatedContainer] whose colour smoothly
/// transitions over [duration].
class NeuralColorContainer extends StatelessWidget {
  final Color color;
  final Duration duration;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;

  const NeuralColorContainer({
    super.key,
    required this.color,
    this.duration = const Duration(milliseconds: 500),
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeInOut,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: borderRadius,
      ),
      child: child,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// D) Dynamic Color Transition System (ColorTween helpers)
// ─────────────────────────────────────────────────────────────────────────

/// Smooth color transition widget using TweenAnimationBuilder.
/// Use this to wrap any widget that needs smooth color transitions
/// based on risk level or state changes.
class SmoothColorTransition extends StatelessWidget {
  final Color targetColor;
  final Duration duration;
  final Widget Function(BuildContext context, Color color) builder;

  const SmoothColorTransition({
    super.key,
    required this.targetColor,
    this.duration = const Duration(milliseconds: 500),
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: targetColor),
      duration: duration,
      builder: (context, color, _) {
        return builder(context, color ?? targetColor);
      },
    );
  }
}

/// Animates a gradient transition. Provide two [Color] stops and the
/// widget will smoothly interpolate between old and new values.
class SmoothGradientTransition extends StatelessWidget {
  final Color topColor;
  final Color bottomColor;
  final Duration duration;
  final Widget child;

  const SmoothGradientTransition({
    super.key,
    required this.topColor,
    required this.bottomColor,
    this.duration = const Duration(milliseconds: 500),
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: topColor),
      duration: duration,
      builder: (context, top, _) {
        return TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: bottomColor),
          duration: duration,
          builder: (context, bottom, _) {
            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    top ?? topColor,
                    bottom ?? bottomColor,
                  ],
                ),
              ),
              child: child,
            );
          },
        );
      },
    );
  }
}
