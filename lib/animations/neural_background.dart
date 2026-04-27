import 'dart:math';
import 'package:flutter/material.dart';

/// Layer 1 – Ambient neural background.
///
/// Renders 30 floating particles with faint connecting lines on a slow
/// animation loop (~30 s).  Wrapped in [IgnorePointer] and
/// [RepaintBoundary] so it never intercepts gestures or causes parent
/// rebuilds.
///
/// Usage:
/// ```dart
/// Stack(children: [
///   const NeuralBackground(),
///   Scaffold(backgroundColor: Colors.transparent, ...),
/// ])
/// ```
class NeuralBackground extends StatefulWidget {
  /// Number of particles (keep ≤ 40 for 60 fps).
  final int particleCount;

  /// Overall widget opacity (5–10 % range).
  final double opacity;

  /// Full loop duration in seconds.
  final int loopSeconds;

  const NeuralBackground({
    super.key,
    this.particleCount = 30,
    this.opacity = 0.07,
    this.loopSeconds = 30,
  });

  @override
  State<NeuralBackground> createState() => _NeuralBackgroundState();
}

class _NeuralBackgroundState extends State<NeuralBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: widget.loopSeconds),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // IgnorePointer → no hit‑testing; RepaintBoundary → isolated layer.
    return IgnorePointer(
      child: RepaintBoundary(
        child: Opacity(
          opacity: widget.opacity,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _NeuralPainter(
                  progress: _controller.value,
                  particleCount: widget.particleCount,
                ),
                size: Size.infinite,
              );
            },
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Particle model (deterministic seed so no allocation per frame).
// ─────────────────────────────────────────────────────────────────────────────
class _Particle {
  final double baseX; // 0‑1 normalised
  final double baseY;
  final double radius;
  final double speed; // multiplier on the shared progress
  final double phase; // offset for sin/cos

  const _Particle({
    required this.baseX,
    required this.baseY,
    required this.radius,
    required this.speed,
    required this.phase,
  });
}

class _NeuralPainter extends CustomPainter {
  final double progress; // 0‑1 animation value
  final int particleCount;

  late final List<_Particle> _particles;

  static const double _connectionDistance = 0.18; // normalised

  _NeuralPainter({
    required this.progress,
    required this.particleCount,
  }) {
    final rng = Random(42); // deterministic seed → stable layout
    _particles = List.generate(particleCount, (_) {
      return _Particle(
        baseX: rng.nextDouble(),
        baseY: rng.nextDouble(),
        radius: 1.2 + rng.nextDouble() * 1.8,
        speed: 0.3 + rng.nextDouble() * 0.7,
        phase: rng.nextDouble() * 2 * pi,
      );
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0xFF00F5FF)
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()
      ..color = const Color(0xFF00F5FF)
      ..style = PaintingStyle.fill;

    // Pre‑compute screen positions.
    final positions = <Offset>[];
    for (final p in _particles) {
      final t = progress * 2 * pi * p.speed + p.phase;
      final dx = (p.baseX + 0.03 * sin(t)) * size.width;
      final dy = (p.baseY + 0.03 * cos(t * 0.7)) * size.height;
      positions.add(Offset(dx, dy));
    }

    // Draw connecting lines for nearby particles.
    final connDist = _connectionDistance * size.width;
    for (int i = 0; i < positions.length; i++) {
      for (int j = i + 1; j < positions.length; j++) {
        final d = (positions[i] - positions[j]).distance;
        if (d < connDist) {
          linePaint.color = const Color(0xFF00F5FF)
              .withValues(alpha: (1 - d / connDist) * 0.4);
          canvas.drawLine(positions[i], positions[j], linePaint);
        }
      }
    }

    // Draw particles.
    for (int i = 0; i < positions.length; i++) {
      dotPaint.color = const Color(0xFF00F5FF).withValues(alpha: 0.6);
      canvas.drawCircle(positions[i], _particles[i].radius, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _NeuralPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
