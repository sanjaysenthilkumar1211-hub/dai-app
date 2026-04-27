import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rive/rive.dart' hide PaintingStyle, Animation;

import '../avatar/avatar_state.dart';
import '../avatar/emotion_state.dart';
import '../providers/avatar_provider.dart';
import '../theme/neural_theme.dart';
import 'character_state_mapper.dart';
import 'rive_controller.dart';

/// A realistic, human-like animated 3D character driven by DAI + Emotion.
///
/// Tries to load `assets/rive/brain_character.riv`.
/// If the asset is missing it renders a high-fidelity procedural human
/// with anatomically-correct proportions, volumetric 3D shading, realistic
/// skin/hair/fabric rendering, subsurface scattering simulation, rim lighting,
/// and multiple layered idle animations (breathing, sway, weight-shift,
/// micro head-tilt, arm pendulum).
///
/// All animations target 60 fps via independent [AnimationController]s.
class BrainCharacter extends StatefulWidget {
  final double size;
  const BrainCharacter({super.key, this.size = 260});

  @override
  State<BrainCharacter> createState() => _BrainCharacterState();
}

class _BrainCharacterState extends State<BrainCharacter>
    with TickerProviderStateMixin {
  // ── Rive path ──────────────────────────────────────────────────
  static const _rivePath = 'assets/rive/brain_character.riv';

  // ── Rive state ─────────────────────────────────────────────────
  final RiveCharacterController _riveCtrl = RiveCharacterController();
  bool _riveAvailable = false;
  bool _riveChecked = false;

  // ── Procedural animation controllers ───────────────────────────
  late AnimationController _breathCtrl;
  late AnimationController _headShakeCtrl;
  late AnimationController _blinkCtrl;
  late AnimationController _glowPulseCtrl;
  late AnimationController _swayCtrl;
  late AnimationController _armSwayCtrl;
  late AnimationController _headTiltCtrl;
  late AnimationController _weightShiftCtrl;

  late Animation<double> _breathAnim;
  late Animation<double> _headShakeAnim;
  late Animation<double> _blinkAnim;
  late Animation<double> _glowPulseAnim;
  late Animation<double> _swayAnim;
  late Animation<double> _armSwayAnim;
  late Animation<double> _headTiltAnim;
  late Animation<double> _weightShiftAnim;

  AvatarState? _lastState;

  // ── Init ───────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _initProceduralControllers();
    _checkRiveAsset();
  }

  void _initProceduralControllers() {
    // Primary breathing — slow chest rise/fall
    _breathCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 4000))
      ..repeat(reverse: true);
    _breathAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _breathCtrl, curve: Curves.easeInOut));

    // Stress head shake
    _headShakeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300));
    _headShakeAnim = Tween<double>(begin: -1.0, end: 1.0).animate(
        CurvedAnimation(parent: _headShakeCtrl, curve: Curves.easeInOut));

    // Blink
    _blinkCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 180));
    _blinkAnim = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(parent: _blinkCtrl, curve: Curves.easeInOut));
    _startBlinkLoop();

    // Glow pulse
    _glowPulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000))
      ..repeat(reverse: true);
    _glowPulseAnim = Tween<double>(begin: 0.6, end: 1.0).animate(
        CurvedAnimation(parent: _glowPulseCtrl, curve: Curves.easeInOut));

    // Gentle body sway (natural idle)
    _swayCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 6000))
      ..repeat(reverse: true);
    _swayAnim = Tween<double>(begin: -1.0, end: 1.0).animate(
        CurvedAnimation(parent: _swayCtrl, curve: Curves.easeInOut));

    // Arm pendulum (slight counter-sway)
    _armSwayCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 5200))
      ..repeat(reverse: true);
    _armSwayAnim = Tween<double>(begin: -1.0, end: 1.0).animate(
        CurvedAnimation(parent: _armSwayCtrl, curve: Curves.easeInOut));

    // Micro head tilt
    _headTiltCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 7000))
      ..repeat(reverse: true);
    _headTiltAnim = Tween<double>(begin: -1.0, end: 1.0).animate(
        CurvedAnimation(parent: _headTiltCtrl, curve: Curves.easeInOut));

    // Weight shift (hip sway)
    _weightShiftCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 8000))
      ..repeat(reverse: true);
    _weightShiftAnim = Tween<double>(begin: -1.0, end: 1.0).animate(
        CurvedAnimation(parent: _weightShiftCtrl, curve: Curves.easeInOut));
  }

  void _startBlinkLoop() async {
    while (mounted) {
      await Future.delayed(Duration(
          milliseconds: 2200 + math.Random().nextInt(3500)));
      if (!mounted) return;
      await _blinkCtrl.forward();
      if (!mounted) return;
      await _blinkCtrl.reverse();
      // Occasional double blink
      if (math.Random().nextDouble() < 0.2) {
        await Future.delayed(const Duration(milliseconds: 120));
        if (!mounted) return;
        await _blinkCtrl.forward();
        if (!mounted) return;
        await _blinkCtrl.reverse();
      }
    }
  }

  Future<void> _checkRiveAsset() async {
    try {
      final loader = FileLoader.fromAsset(
        _rivePath,
        riveFactory: Factory.rive,
      );
      final file = await loader.file();
      // ignore: unnecessary_null_comparison
      if (file != null && mounted) {
        setState(() {
          _riveAvailable = true;
          _riveChecked = true;
        });
      } else {
        if (mounted) setState(() => _riveChecked = true);
      }
      loader.dispose();
    } catch (_) {
      if (mounted) setState(() => _riveChecked = true);
    }
  }

  // ── State Sync ─────────────────────────────────────────────────

  void _syncState(AvatarProvider provider) {
    final state = provider.avatarState;

    if (_riveAvailable) {
      final daiVal =
          CharacterStateMapper.fusionToRiveDai(provider.fusionScore);
      _riveCtrl.setDai(daiVal);
      _riveCtrl.setEmotion(
          CharacterStateMapper.emotionToRive(provider.emotion));
    }

    if (_lastState == state) return;
    _lastState = state;

    _breathCtrl.duration =
        Duration(milliseconds: state.breathingDurationMs);

    if (state.shouldShake) {
      if (!_headShakeCtrl.isAnimating) _headShakeCtrl.repeat(reverse: true);
    } else {
      _headShakeCtrl.stop();
      _headShakeCtrl.value = 0.5;
    }

    _glowPulseCtrl.duration = Duration(
        milliseconds: state == AvatarState.overloadCritical ? 600 : 2000);

    // Adjust sway speed based on stress
    _swayCtrl.duration = Duration(
        milliseconds: state == AvatarState.overloadCritical
            ? 3000
            : state == AvatarState.stressedHigh
                ? 4500
                : 6000);
  }

  // ── Dispose ────────────────────────────────────────────────────

  @override
  void dispose() {
    _breathCtrl.dispose();
    _headShakeCtrl.dispose();
    _blinkCtrl.dispose();
    _glowPulseCtrl.dispose();
    _swayCtrl.dispose();
    _armSwayCtrl.dispose();
    _headTiltCtrl.dispose();
    _weightShiftCtrl.dispose();
    _riveCtrl.dispose();
    super.dispose();
  }

  // ── Build ──────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Consumer<AvatarProvider>(
      builder: (context, provider, _) {
        _syncState(provider);

        if (!_riveChecked) {
          return SizedBox(
            width: widget.size,
            height: widget.size,
            child: const Center(
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: NeuralTheme.cyan)),
          );
        }

        if (_riveAvailable) {
          return _buildRiveCharacter(provider);
        }

        return _buildProceduralCharacter(provider);
      },
    );
  }

  // ── Rive Character ─────────────────────────────────────────────

  Widget _buildRiveCharacter(AvatarProvider provider) {
    final state = provider.avatarState;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          _AnimatedGlow(
            listenable: _glowPulseAnim,
            size: widget.size * 0.85,
            state: state,
            glowAnim: _glowPulseAnim,
          ),
          SizedBox(
            width: widget.size * 0.8,
            height: widget.size * 0.8,
            child: RiveWidgetBuilder(
              fileLoader: FileLoader.fromAsset(
                _rivePath,
                riveFactory: Factory.rive,
              ),
              stateMachineSelector: StateMachineSelector.byName(
                  CharacterStateMapper.stateMachineName),
              builder: (context, riveState) {
                if (riveState is RiveLoaded) {
                  if (!_riveCtrl.isAttached) {
                    _riveCtrl.attach(riveState.controller);
                  }
                  return RiveWidget(controller: riveState.controller);
                }
                if (riveState is RiveFailed) {
                  return const SizedBox.shrink();
                }
                return const Center(
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: NeuralTheme.cyan));
              },
            ),
          ),
          Positioned(
            bottom: 0,
            child: _stateLabel(state),
          ),
        ],
      ),
    );
  }

  // ── Procedural Human Character ─────────────────────────────────

  Widget _buildProceduralCharacter(AvatarProvider provider) {
    final state = provider.avatarState;
    final size = widget.size;

    return SizedBox(
      width: size,
      height: size * 1.35,
      child: _AnimatedMerge(
        listenable: Listenable.merge([
          _breathAnim,
          _headShakeAnim,
          _blinkAnim,
          _glowPulseAnim,
          _swayAnim,
          _armSwayAnim,
          _headTiltAnim,
          _weightShiftAnim,
        ]),
        builder: (context, _) {
          final breathT = _breathAnim.value;
          final shakeX = state.shouldShake
              ? _headShakeAnim.value *
                  (state == AvatarState.overloadCritical ? 4.0 : 2.0)
              : 0.0;
          final blinkT = _blinkAnim.value;
          final glowT = _glowPulseAnim.value;
          final swayT = _swayAnim.value;
          final armSwayT = _armSwayAnim.value;
          final headTiltT = _headTiltAnim.value;
          final weightShiftT = _weightShiftAnim.value;

          return Stack(
            alignment: Alignment.center,
            children: [
              // ── Volumetric aura glow ──
              Positioned(
                top: size * 0.02,
                child: Center(
                  child: Container(
                    width: size * 0.65,
                    height: size * 0.65,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          state.glowColor.withValues(alpha: 0.15 * glowT),
                          state.auraColor.withValues(alpha: 0.04 * glowT),
                          Colors.transparent,
                        ],
                        stops: const [0.15, 0.5, 1.0],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: state.glowColor
                              .withValues(alpha: 0.18 * glowT),
                          blurRadius: state.glowSpread * glowT * 0.8,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ── Character body with natural sway ──
              Transform.translate(
                offset: Offset(
                  shakeX + swayT * 1.2,
                  breathT * -1.5,
                ),
                child: CustomPaint(
                  size: Size(size * 0.82, size * 1.26),
                  painter: _HumanCharacterPainter(
                    state: state,
                    emotion: provider.emotion,
                    breathT: breathT,
                    blinkT: blinkT,
                    glowT: glowT,
                    swayT: swayT,
                    armSwayT: armSwayT,
                    headTiltT: headTiltT,
                    weightShiftT: weightShiftT,
                  ),
                ),
              ),

              // ── Overload flicker ──
              if (state == AvatarState.overloadCritical)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 100),
                      opacity: (glowT > 0.85) ? 0.08 : 0.0,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: NeuralTheme.red.withValues(alpha: 0.1),
                        ),
                      ),
                    ),
                  ),
                ),

              // ── State label ──
              Positioned(
                bottom: 0,
                child: _stateLabel(state),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _stateLabel(AvatarState state) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: state.glowColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: state.glowColor.withValues(alpha: 0.3)),
      ),
      child: Text(
        state.label.toUpperCase(),
        style: TextStyle(
          color: state.glowColor,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.5,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Realistic human character painter — anatomically proportioned,
// volumetric 3D shading, rim lighting, subsurface scattering simulation
// ═══════════════════════════════════════════════════════════════════════

class _HumanCharacterPainter extends CustomPainter {
  final AvatarState state;
  final EmotionState emotion;
  final double breathT;
  final double blinkT;
  final double glowT;
  final double swayT;
  final double armSwayT;
  final double headTiltT;
  final double weightShiftT;

  _HumanCharacterPainter({
    required this.state,
    required this.emotion,
    required this.breathT,
    required this.blinkT,
    required this.glowT,
    required this.swayT,
    required this.armSwayT,
    required this.headTiltT,
    required this.weightShiftT,
  });

  // ── Palette ────────────────────────────────────────────────────

  Color get _accent {
    switch (state) {
      case AvatarState.calmNeutral:
        return const Color(0xFF00D2FF);
      case AvatarState.calmHappy:
        return const Color(0xFF00F5A0);
      case AvatarState.anxiousModerate:
        return const Color(0xFF7C4DFF);
      case AvatarState.stressedHigh:
        return const Color(0xFFFF6B35);
      case AvatarState.overloadCritical:
        return const Color(0xFFFF1744);
    }
  }

  // Realistic skin tones — warm undertone
  static const _skinBase = Color(0xFFE8B896);
  static const _skinHighlight = Color(0xFFFCDBC4);
  static const _skinMid = Color(0xFFDEA882);
  static const _skinShadow = Color(0xFFC48B64);
  static const _skinDeepShadow = Color(0xFFAA7450);
  // Subsurface scattering warm tint
  static const _skinSSS = Color(0xFFFF9E7A);

  // Hair
  static const _hairBase = Color(0xFF0F0F1E);
  static const _hairHighlight = Color(0xFF2A2A42);
  static const _hairDeep = Color(0xFF080812);

  // Clothing
  static const _jacketBase = Color(0xFF121218);
  static const _jacketHighlight = Color(0xFF1E1E28);
  static const _jacketShadow = Color(0xFF0A0A10);
  static const _pantsBase = Color(0xFF16161E);
  static const _pantsHighlight = Color(0xFF222230);

  // Lip color
  static const _lipBase = Color(0xFFC47A6A);
  static const _lipDark = Color(0xFFA65A4A);

  // Light direction (simulated top-left key light)
  static const _lightDirX = -0.35;
  static const _lightDirY = -0.5;

  // ── Paint dispatch ─────────────────────────────────────────────

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    // Human proportions: ~7 head-heights for stylized realistic
    final headH = h / 7.2;
    final headW = headH * 0.82;
    final headCY = headH * 0.55;

    // Anatomical anchor points
    final neckBase = headCY + headH * 0.52;
    final shoulderY = neckBase + headH * 0.15;
    final chestY = shoulderY + headH * 0.8;
    final waistY = chestY + headH * 0.55;
    final hipY = waistY + headH * 0.35;
    final kneeY = hipY + headH * 1.35;
    final ankleY = kneeY + headH * 1.2;
    final shoulderW = headW * 2.1;

    // Weight shift offset
    final wShift = weightShiftT * 1.5;

    // ── Layer order (back → front) ──
    _drawAmbientShadow(canvas, cx + wShift, ankleY + headH * 0.15, shoulderW);
    _drawBackHair(canvas, cx, headCY, headW, headH);
    _drawLegs(canvas, cx + wShift * 0.3, hipY, kneeY, ankleY, headW, headH);
    _drawShoes(canvas, cx + wShift * 0.3, ankleY, headW, headH);
    _drawTorso(canvas, cx, shoulderY, chestY, waistY, hipY, shoulderW, headW, headH);
    _drawJacketDetails(canvas, cx, shoulderY, chestY, waistY, hipY, shoulderW, headW, headH);
    _drawArms(canvas, cx, shoulderY, hipY, shoulderW, headW, headH);
    _drawHands(canvas, cx, shoulderY, hipY, shoulderW, headW, headH);
    _drawNeck(canvas, cx, neckBase, shoulderY, headW, headH);
    _drawHead(canvas, cx, headCY, headW, headH);
    _drawEars(canvas, cx, headCY, headW, headH);
    _drawHair(canvas, cx, headCY, headW, headH);
    _drawFace(canvas, cx, headCY, headW, headH);
    _drawGlasses(canvas, cx, headCY, headW, headH);
    _drawRimLight(canvas, cx, headCY, headW, headH, shoulderY, hipY, shoulderW);

    if (state.showStressOverlay) {
      _drawStressEffects(canvas, cx, headCY, headW, headH);
    }
  }

  // ── Ambient ground shadow ──────────────────────────────────────

  void _drawAmbientShadow(Canvas canvas, double cx, double y, double w) {
    final shadowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0x40000000),
          const Color(0x15000000),
          Colors.transparent,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCenter(
          center: Offset(cx, y), width: w * 0.8, height: w * 0.15));
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, y), width: w * 0.8, height: w * 0.15),
      shadowPaint,
    );
  }

  // ── Back hair layer ────────────────────────────────────────────

  void _drawBackHair(
      Canvas canvas, double cx, double headCY, double headW, double headH) {
    final tilt = headTiltT * 0.012;
    canvas.save();
    canvas.translate(cx, headCY);
    canvas.rotate(tilt);
    canvas.translate(-cx, -headCY);

    final path = Path()
      ..moveTo(cx - headW * 0.58, headCY + headH * 0.35)
      ..quadraticBezierTo(
          cx - headW * 0.62, headCY - headH * 0.2, cx, headCY - headH * 0.52)
      ..quadraticBezierTo(
          cx + headW * 0.62, headCY - headH * 0.2, cx + headW * 0.58, headCY + headH * 0.35)
      ..lineTo(cx + headW * 0.48, headCY + headH * 0.55)
      ..quadraticBezierTo(cx, headCY + headH * 0.65, cx - headW * 0.48, headCY + headH * 0.55)
      ..close();

    canvas.drawPath(path, Paint()..color = _hairDeep);
    canvas.restore();
  }

  // ── Legs with anatomical form ──────────────────────────────────

  void _drawLegs(Canvas canvas, double cx, double hipY, double kneeY,
      double ankleY, double headW, double headH) {
    final thighW = headW * 0.38;
    final calfW = headW * 0.30;
    final gap = headW * 0.05;

    for (final side in [-1.0, 1.0]) {
      final legCX = cx + side * (gap + thighW * 0.35);
      // Weight shift: standing leg is slightly straighter
      final shift = side * weightShiftT * 0.8;

      // Thigh — organic curve
      final thighPath = Path()
        ..moveTo(legCX - thighW * 0.52, hipY)
        ..cubicTo(
          legCX - thighW * 0.55 + shift, hipY + (kneeY - hipY) * 0.3,
          legCX - calfW * 0.48 + shift, kneeY - headH * 0.1,
          legCX - calfW * 0.42, kneeY,
        )
        ..lineTo(legCX + calfW * 0.42, kneeY)
        ..cubicTo(
          legCX + thighW * 0.48 + shift, kneeY - headH * 0.1,
          legCX + thighW * 0.55 + shift, hipY + (kneeY - hipY) * 0.3,
          legCX + thighW * 0.52, hipY,
        )
        ..close();

      // 3D pant gradient — cylindrical shading
      canvas.drawPath(
        thighPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              _pantsBase,
              _pantsHighlight,
              _pantsHighlight,
              _pantsBase,
              const Color(0xFF0E0E16),
            ],
            stops: const [0.0, 0.25, 0.45, 0.72, 1.0],
          ).createShader(Rect.fromLTWH(
              legCX - thighW * 0.55, hipY, thighW * 1.1, kneeY - hipY)),
      );

      // Calf
      final calfPath = Path()
        ..moveTo(legCX - calfW * 0.42, kneeY)
        ..cubicTo(
          legCX - calfW * 0.5, kneeY + (ankleY - kneeY) * 0.35,
          legCX - calfW * 0.35, ankleY - headH * 0.05,
          legCX - calfW * 0.3, ankleY,
        )
        ..lineTo(legCX + calfW * 0.3, ankleY)
        ..cubicTo(
          legCX + calfW * 0.35, ankleY - headH * 0.05,
          legCX + calfW * 0.5, kneeY + (ankleY - kneeY) * 0.35,
          legCX + calfW * 0.42, kneeY,
        )
        ..close();

      canvas.drawPath(
        calfPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              _pantsBase,
              _pantsHighlight,
              _pantsBase,
            ],
            stops: const [0.0, 0.4, 1.0],
          ).createShader(Rect.fromLTWH(
              legCX - calfW * 0.5, kneeY, calfW, ankleY - kneeY)),
      );

      // Knee shadow/highlight
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(legCX - side * calfW * 0.05, kneeY + headH * 0.03),
          width: calfW * 0.55,
          height: headH * 0.12,
        ),
        Paint()..color = const Color(0x0CFFFFFF),
      );

      // Fabric crease lines
      for (int i = 1; i <= 2; i++) {
        final y = hipY + (kneeY - hipY) * (0.25 + i * 0.22);
        canvas.drawLine(
          Offset(legCX - thighW * 0.15, y),
          Offset(legCX + thighW * 0.2, y + headH * 0.02),
          Paint()
            ..color = const Color(0x08FFFFFF)
            ..strokeWidth = 0.6
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  // ── Shoes — realistic sneakers ─────────────────────────────────

  void _drawShoes(Canvas canvas, double cx, double ankleY, double headW,
      double headH) {
    final calfW = headW * 0.30;
    final gap = headW * 0.05;
    final thighW = headW * 0.38;
    final shoeH = headH * 0.28;
    final shoeW = headW * 0.42;

    for (final side in [-1.0, 1.0]) {
      final legCX = cx + side * (gap + thighW * 0.35);
      final toeX = legCX + side * shoeW * 0.08;

      // Sole
      final soleRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(toeX, ankleY + shoeH * 0.82),
          width: shoeW * 1.08,
          height: shoeH * 0.18,
        ),
        Radius.circular(shoeH * 0.08),
      );
      canvas.drawRRect(soleRect, Paint()..color = const Color(0xFF333333));

      // Shoe body with 3D gradient
      final shoeRect = RRect.fromRectAndCorners(
        Rect.fromCenter(
          center: Offset(toeX, ankleY + shoeH * 0.38),
          width: shoeW,
          height: shoeH * 0.75,
        ),
        topLeft: Radius.circular(shoeH * 0.35),
        topRight: Radius.circular(shoeH * 0.35),
        bottomLeft: Radius.circular(shoeH * 0.18),
        bottomRight: Radius.circular(shoeH * 0.18),
      );
      canvas.drawRRect(
        shoeRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF2A2A38),
              const Color(0xFF1A1A24),
            ],
          ).createShader(Rect.fromCenter(
              center: Offset(toeX, ankleY + shoeH * 0.38),
              width: shoeW,
              height: shoeH * 0.75)),
      );

      // Accent stripe
      final stripePath = Path()
        ..moveTo(toeX - side * shoeW * 0.35, ankleY + shoeH * 0.15)
        ..quadraticBezierTo(
          toeX + side * shoeW * 0.05,
          ankleY + shoeH * 0.5,
          toeX + side * shoeW * 0.35,
          ankleY + shoeH * 0.25,
        );
      canvas.drawPath(
        stripePath,
        Paint()
          ..color = _accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round,
      );

      // Shoe highlight
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(toeX - side * shoeW * 0.08, ankleY + shoeH * 0.18),
            width: shoeW * 0.4,
            height: shoeH * 0.12,
          ),
          Radius.circular(shoeH * 0.06),
        ),
        Paint()..color = const Color(0x0EFFFFFF),
      );
    }
  }

  // ── Torso — anatomical, with jacket ────────────────────────────

  void _drawTorso(Canvas canvas, double cx, double shoulderY, double chestY,
      double waistY, double hipY, double shoulderW, double headW,
      double headH) {
    final waistW = shoulderW * 0.78;
    final hipW = shoulderW * 0.82;

    // Torso with natural V-taper shape
    final torsoPath = Path()
      ..moveTo(cx - shoulderW * 0.5, shoulderY + headH * 0.06)
      // Left shoulder curve
      ..quadraticBezierTo(
          cx - shoulderW * 0.52, shoulderY - headH * 0.02,
          cx - shoulderW * 0.35, shoulderY - headH * 0.04)
      // Across shoulders (slight upward bow)
      ..quadraticBezierTo(
          cx, shoulderY - headH * 0.08,
          cx + shoulderW * 0.35, shoulderY - headH * 0.04)
      // Right shoulder curve
      ..quadraticBezierTo(
          cx + shoulderW * 0.52, shoulderY - headH * 0.02,
          cx + shoulderW * 0.5, shoulderY + headH * 0.06)
      // Right side down to waist (V-taper)
      ..cubicTo(
          cx + shoulderW * 0.48, chestY,
          cx + waistW * 0.52, waistY - headH * 0.1,
          cx + waistW * 0.5, waistY)
      // Waist to hip
      ..quadraticBezierTo(
          cx + hipW * 0.52, hipY - headH * 0.1,
          cx + hipW * 0.48, hipY)
      // Across bottom
      ..quadraticBezierTo(cx, hipY + headH * 0.05, cx - hipW * 0.48, hipY)
      // Left hip to waist
      ..quadraticBezierTo(
          cx - hipW * 0.52, hipY - headH * 0.1,
          cx - waistW * 0.5, waistY)
      // Left side up
      ..cubicTo(
          cx - waistW * 0.52, waistY - headH * 0.1,
          cx - shoulderW * 0.48, chestY,
          cx - shoulderW * 0.5, shoulderY + headH * 0.06)
      ..close();

    // Jacket — multi-stop gradient for 3D cylindrical form
    canvas.drawPath(
      torsoPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            _jacketShadow,
            _jacketBase,
            _jacketHighlight,
            _jacketHighlight,
            _jacketBase,
            _jacketShadow,
          ],
          stops: const [0.0, 0.12, 0.32, 0.55, 0.78, 1.0],
        ).createShader(Rect.fromLTRB(
            cx - shoulderW * 0.52, shoulderY, cx + shoulderW * 0.52, hipY)),
    );

    // Vertical lighting gradient overlay
    canvas.drawPath(
      torsoPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0x0CFFFFFF),
            Colors.transparent,
            const Color(0x08000000),
          ],
          stops: const [0.0, 0.4, 1.0],
        ).createShader(Rect.fromLTRB(
            cx - shoulderW * 0.5, shoulderY, cx + shoulderW * 0.5, hipY)),
    );

    // Chest breathing rise
    final chestMidY = shoulderY + (chestY - shoulderY) * 0.5;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - headW * 0.05, chestMidY),
        width: shoulderW * 0.45,
        height: headH * (0.2 + breathT * 0.08),
      ),
      Paint()..color = Color.fromRGBO(255, 255, 255, 0.02 + breathT * 0.02),
    );
  }

  // ── Jacket details ─────────────────────────────────────────────

  void _drawJacketDetails(Canvas canvas, double cx, double shoulderY,
      double chestY, double waistY, double hipY, double shoulderW,
      double headW, double headH) {
    // Center zipper with subtle teeth
    final zipTop = shoulderY + headH * 0.25;
    final zipBot = hipY - headH * 0.06;
    canvas.drawLine(
      Offset(cx, zipTop),
      Offset(cx, zipBot),
      Paint()
        ..color = const Color(0x1AFFFFFF)
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round,
    );

    // Zipper teeth marks
    for (double y = zipTop + 4; y < zipBot - 2; y += 6) {
      canvas.drawLine(
        Offset(cx - 1.2, y),
        Offset(cx + 1.2, y),
        Paint()
          ..color = const Color(0x10FFFFFF)
          ..strokeWidth = 0.6,
      );
    }

    // Zipper pull
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx + 2.5, zipTop + headH * 0.05),
          width: 3.5,
          height: 6,
        ),
        const Radius.circular(1.5),
      ),
      Paint()..color = const Color(0x3AFFFFFF),
    );

    // Collar — stand-up collar with 3D thickness
    final collarH = headH * 0.12;
    final collarW = headW * 0.75;
    final collarPath = Path()
      ..moveTo(cx - collarW * 0.5, shoulderY + headH * 0.02)
      ..quadraticBezierTo(
          cx - collarW * 0.55, shoulderY - collarH * 0.6,
          cx - collarW * 0.15, shoulderY - collarH)
      ..lineTo(cx + collarW * 0.15, shoulderY - collarH)
      ..quadraticBezierTo(
          cx + collarW * 0.55, shoulderY - collarH * 0.6,
          cx + collarW * 0.5, shoulderY + headH * 0.02);
    canvas.drawPath(
      collarPath,
      Paint()
        ..color = _jacketHighlight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );

    // Collar inner shadow
    canvas.drawPath(
      collarPath,
      Paint()
        ..color = const Color(0x18FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round,
    );

    // ── Neural logo on chest — subtle embossed effect ──
    final logoY = shoulderY + (waistY - shoulderY) * 0.32;
    final logoR = headW * 0.12;

    // Embossed circle
    canvas.drawCircle(
      Offset(cx, logoY),
      logoR,
      Paint()..color = _accent.withValues(alpha: 0.2 * glowT),
    );
    canvas.drawCircle(
      Offset(cx, logoY),
      logoR,
      Paint()
        ..color = _accent.withValues(alpha: 0.15 * glowT)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Neural nodes
    for (int i = 0; i < 6; i++) {
      final angle = i * math.pi * 2 / 6 - math.pi / 2;
      final nr = logoR * 0.55;
      canvas.drawCircle(
        Offset(cx + nr * math.cos(angle), logoY + nr * math.sin(angle)),
        1.5,
        Paint()..color = _accent.withValues(alpha: 0.22 * glowT),
      );
      // Connection lines
      final nextAngle = (i + 1) * math.pi * 2 / 6 - math.pi / 2;
      canvas.drawLine(
        Offset(cx + nr * math.cos(angle), logoY + nr * math.sin(angle)),
        Offset(cx + nr * math.cos(nextAngle), logoY + nr * math.sin(nextAngle)),
        Paint()
          ..color = _accent.withValues(alpha: 0.12 * glowT)
          ..strokeWidth = 0.6,
      );
    }

    // Pocket welts
    final pocketY = waistY - headH * 0.12;
    for (final side in [-1.0, 1.0]) {
      canvas.drawLine(
        Offset(cx + side * headW * 0.15, pocketY),
        Offset(cx + side * headW * 0.55, pocketY + headH * 0.02),
        Paint()
          ..color = const Color(0x0DFFFFFF)
          ..strokeWidth = 1.0
          ..strokeCap = StrokeCap.round,
      );
    }

    // Hem line
    canvas.drawLine(
      Offset(cx - shoulderW * 0.35, hipY - 1),
      Offset(cx + shoulderW * 0.35, hipY - 1),
      Paint()
        ..color = const Color(0x0AFFFFFF)
        ..strokeWidth = 1.0,
    );
  }

  // ── Arms — anatomical with sleeve, sway animation ──────────────

  void _drawArms(Canvas canvas, double cx, double shoulderY, double hipY,
      double shoulderW, double headW, double headH) {
    final armLen = headH * 1.9;
    final upperArmW = headW * 0.28;
    final forearmW = headW * 0.24;

    for (final side in [-1.0, 1.0]) {
      final sx = cx + side * shoulderW * 0.49;
      // Arm sway — opposite directions, slight pendulum
      final sway = side * armSwayT * headH * 0.04;
      final elbowX = sx + side * headW * 0.12 + sway;
      final elbowY = shoulderY + armLen * 0.48;
      final wristX = elbowX + side * headW * 0.04 - sway * 0.5;
      final wristY = shoulderY + armLen * 0.92;

      // Upper arm — organic tapered shape
      final upperPath = Path()
        ..moveTo(sx - upperArmW * 0.3 * side, shoulderY + headH * 0.04)
        ..cubicTo(
          sx - upperArmW * 0.4 * side + sway * 0.3, shoulderY + headH * 0.15,
          elbowX - upperArmW * 0.45, elbowY - headH * 0.05,
          elbowX - upperArmW * 0.35, elbowY,
        )
        ..lineTo(elbowX + upperArmW * 0.35, elbowY)
        ..cubicTo(
          elbowX + upperArmW * 0.45, elbowY - headH * 0.05,
          sx + upperArmW * 0.5 * side + sway * 0.3, shoulderY + headH * 0.15,
          sx + upperArmW * 0.6 * side, shoulderY + headH * 0.04,
        )
        ..close();

      canvas.drawPath(
        upperPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: side < 0
                ? [_jacketShadow, _jacketHighlight, _jacketBase]
                : [_jacketBase, _jacketHighlight, _jacketShadow],
            stops: const [0.0, 0.45, 1.0],
          ).createShader(Rect.fromLTWH(
              (sx < elbowX ? sx : elbowX) - upperArmW, shoulderY,
              upperArmW * 3, elbowY - shoulderY)),
      );

      // Forearm
      final forePath = Path()
        ..moveTo(elbowX - forearmW * 0.38, elbowY)
        ..cubicTo(
          elbowX - forearmW * 0.4, elbowY + (wristY - elbowY) * 0.3,
          wristX - forearmW * 0.3, wristY - headH * 0.05,
          wristX - forearmW * 0.25, wristY,
        )
        ..lineTo(wristX + forearmW * 0.25, wristY)
        ..cubicTo(
          wristX + forearmW * 0.3, wristY - headH * 0.05,
          elbowX + forearmW * 0.4, elbowY + (wristY - elbowY) * 0.3,
          elbowX + forearmW * 0.38, elbowY,
        )
        ..close();

      canvas.drawPath(
        forePath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [_jacketBase, _jacketHighlight, _jacketBase],
          ).createShader(Rect.fromLTWH(
              wristX - forearmW, elbowY, forearmW * 2, wristY - elbowY)),
      );

      // Elbow fold shadow
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(elbowX, elbowY + headH * 0.01),
          width: upperArmW * 0.5,
          height: headH * 0.06,
        ),
        0,
        math.pi,
        false,
        Paint()
          ..color = const Color(0x0CFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6,
      );

      // Sleeve cuff
      canvas.drawLine(
        Offset(wristX - forearmW * 0.28, wristY),
        Offset(wristX + forearmW * 0.28, wristY),
        Paint()
          ..color = const Color(0x15FFFFFF)
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  // ── Hands — anatomical with finger articulation ────────────────

  void _drawHands(Canvas canvas, double cx, double shoulderY, double hipY,
      double shoulderW, double headW, double headH) {
    final armLen = headH * 1.9;
    final forearmW = headW * 0.24;

    for (final side in [-1.0, 1.0]) {
      final sx = cx + side * shoulderW * 0.49;
      final sway = side * armSwayT * headH * 0.04;
      final elbowX = sx + side * headW * 0.12 + sway;
      final wristX = elbowX + side * headW * 0.04 - sway * 0.5;
      final wristY = shoulderY + armLen * 0.92;

      final handW = headW * 0.2;
      final handH = headH * 0.22;

      // Palm with 3D skin gradient
      final palmRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(wristX, wristY + handH * 0.35),
          width: handW,
          height: handH * 0.7,
        ),
        Radius.circular(handW * 0.25),
      );
      canvas.drawRRect(
        palmRect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.2, -0.3),
            colors: [_skinHighlight, _skinBase, _skinShadow],
            stops: const [0.0, 0.5, 1.0],
          ).createShader(
              Rect.fromCenter(center: Offset(wristX, wristY + handH * 0.35),
                  width: handW, height: handH * 0.7)),
      );

      // Fingers — 4 with slightly different lengths
      final fingerLens = [0.45, 0.52, 0.48, 0.38];
      for (int i = 0; i < 4; i++) {
        final fx = wristX + (i - 1.5) * handW * 0.23;
        final fLen = handH * fingerLens[i];
        final fy = wristY + handH * 0.65;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(fx, fy + fLen * 0.5),
              width: handW * 0.2,
              height: fLen,
            ),
            Radius.circular(handW * 0.09),
          ),
          Paint()..color = _skinBase,
        );
        // Fingernail hint
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(fx, fy + fLen * 0.88),
              width: handW * 0.14,
              height: fLen * 0.18,
            ),
            Radius.circular(2),
          ),
          Paint()..color = const Color(0xFFF5D5C0),
        );
        // Knuckle shadow
        canvas.drawCircle(
          Offset(fx, fy + fLen * 0.15),
          handW * 0.04,
          Paint()..color = _skinShadow.withValues(alpha: 0.3),
        );
      }

      // Thumb
      final thumbX = wristX + side * handW * 0.52;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(thumbX, wristY + handH * 0.32),
            width: handW * 0.22,
            height: handH * 0.4,
          ),
          Radius.circular(handW * 0.1),
        ),
        Paint()..color = _skinBase,
      );
    }
  }

  // ── Neck with anatomical detail ────────────────────────────────

  void _drawNeck(Canvas canvas, double cx, double neckBase, double shoulderY,
      double headW, double headH) {
    final neckW = headW * 0.38;
    final neckTop = neckBase - headH * 0.02;

    // Neck with cylindrical 3D shading
    final neckRect = Rect.fromCenter(
      center: Offset(cx, (neckTop + shoulderY) / 2),
      width: neckW,
      height: shoulderY - neckTop + headH * 0.08,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(neckRect, Radius.circular(neckW * 0.3)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [_skinShadow, _skinHighlight, _skinMid, _skinShadow],
          stops: const [0.0, 0.35, 0.65, 1.0],
        ).createShader(neckRect),
    );

    // Subtle SSS warm glow on neck
    canvas.drawRRect(
      RRect.fromRectAndRadius(neckRect, Radius.circular(neckW * 0.3)),
      Paint()..color = _skinSSS.withValues(alpha: 0.06),
    );

    // Sternocleidomastoid shadow (neck muscle)
    canvas.drawLine(
      Offset(cx - neckW * 0.15, neckTop + headH * 0.02),
      Offset(cx - neckW * 0.25, shoulderY - headH * 0.02),
      Paint()
        ..color = _skinShadow.withValues(alpha: 0.15)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );

    // Adam's apple highlight
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, neckTop + (shoulderY - neckTop) * 0.4),
        width: neckW * 0.18,
        height: headH * 0.06,
      ),
      Paint()..color = const Color(0x08FFFFFF),
    );
  }

  // ── Head — realistic 3D with proper jaw/skull shape ────────────

  void _drawHead(
      Canvas canvas, double cx, double headCY, double headW, double headH) {
    final tilt = headTiltT * 0.012;

    canvas.save();
    canvas.translate(cx, headCY);
    canvas.rotate(tilt);
    canvas.translate(-cx, -headCY);

    // Head shape: oval with defined jawline (not a perfect circle)
    final headPath = Path();
    // Forehead (wider)
    headPath.moveTo(cx - headW * 0.48, headCY - headH * 0.12);
    headPath.quadraticBezierTo(
        cx - headW * 0.52, headCY - headH * 0.45, cx, headCY - headH * 0.5);
    headPath.quadraticBezierTo(
        cx + headW * 0.52, headCY - headH * 0.45, cx + headW * 0.48, headCY - headH * 0.12);
    // Cheeks (widest)
    headPath.quadraticBezierTo(
        cx + headW * 0.52, headCY + headH * 0.05, cx + headW * 0.48, headCY + headH * 0.15);
    // Jaw narrowing
    headPath.quadraticBezierTo(
        cx + headW * 0.38, headCY + headH * 0.35, cx + headW * 0.12, headCY + headH * 0.46);
    // Chin
    headPath.quadraticBezierTo(
        cx, headCY + headH * 0.5, cx - headW * 0.12, headCY + headH * 0.46);
    // Left jaw
    headPath.quadraticBezierTo(
        cx - headW * 0.38, headCY + headH * 0.35, cx - headW * 0.48, headCY + headH * 0.15);
    headPath.quadraticBezierTo(
        cx - headW * 0.52, headCY + headH * 0.05, cx - headW * 0.48, headCY - headH * 0.12);
    headPath.close();

    // Drop shadow behind head
    canvas.save();
    canvas.translate(2, 3);
    canvas.drawPath(headPath, Paint()..color = const Color(0x28000000));
    canvas.restore();

    // Main skin — multi-layer radial gradient simulating 3D sphere
    canvas.drawPath(
      headPath,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(_lightDirX * 0.5, _lightDirY * 0.5),
          radius: 1.1,
          colors: const [_skinHighlight, _skinBase, _skinMid, _skinShadow],
          stops: const [0.0, 0.35, 0.65, 1.0],
        ).createShader(
            Rect.fromCenter(center: Offset(cx, headCY), width: headW, height: headH)),
    );

    // Subsurface scattering warm tint (ears/nose area)
    canvas.drawPath(
      headPath,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.0, 0.1),
          radius: 0.8,
          colors: [
            _skinSSS.withValues(alpha: 0.08),
            Colors.transparent,
          ],
        ).createShader(
            Rect.fromCenter(center: Offset(cx, headCY), width: headW, height: headH)),
    );

    // Forehead highlight
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - headW * 0.08, headCY - headH * 0.32),
        width: headW * 0.4,
        height: headH * 0.15,
      ),
      Paint()..color = const Color(0x0AFFFFFF),
    );

    // Jaw shadow
    final jawShadowPath = Path()
      ..moveTo(cx - headW * 0.35, headCY + headH * 0.32)
      ..quadraticBezierTo(cx, headCY + headH * 0.48, cx + headW * 0.35, headCY + headH * 0.32);
    canvas.drawPath(
      jawShadowPath,
      Paint()
        ..color = _skinDeepShadow.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  // ── Ears — realistic with concha form ──────────────────────────

  void _drawEars(
      Canvas canvas, double cx, double headCY, double headW, double headH) {
    final tilt = headTiltT * 0.012;
    canvas.save();
    canvas.translate(cx, headCY);
    canvas.rotate(tilt);
    canvas.translate(-cx, -headCY);

    for (final side in [-1.0, 1.0]) {
      final ex = cx + side * headW * 0.49;
      final ey = headCY + headH * 0.02;
      final ew = headW * 0.12;
      final eh = headH * 0.18;

      // Outer ear (helix)
      final earPath = Path()
        ..moveTo(ex, ey - eh * 0.5)
        ..quadraticBezierTo(
            ex + side * ew, ey - eh * 0.3, ex + side * ew * 0.9, ey)
        ..quadraticBezierTo(
            ex + side * ew, ey + eh * 0.4, ex, ey + eh * 0.5)
        ..quadraticBezierTo(
            ex + side * ew * 0.3, ey + eh * 0.2, ex + side * ew * 0.2, ey - eh * 0.1)
        ..quadraticBezierTo(
            ex + side * ew * 0.15, ey - eh * 0.35, ex, ey - eh * 0.5);

      // Ear with SSS warm tint
      canvas.drawPath(
        earPath,
        Paint()..color = _skinMid,
      );
      canvas.drawPath(
        earPath,
        Paint()..color = _skinSSS.withValues(alpha: 0.12),
      );

      // Concha shadow
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(ex + side * ew * 0.25, ey + eh * 0.05),
          width: ew * 0.4,
          height: eh * 0.35,
        ),
        Paint()..color = _skinDeepShadow.withValues(alpha: 0.25),
      );

      // Antihelix ridge
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(ex + side * ew * 0.15, ey - eh * 0.05),
          width: ew * 0.5,
          height: eh * 0.5,
        ),
        side > 0 ? -math.pi * 0.4 : math.pi * 0.4,
        math.pi * 0.8,
        false,
        Paint()
          ..color = _skinShadow.withValues(alpha: 0.2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    }
    canvas.restore();
  }

  // ── Hair — volumetric with layers and highlights ───────────────

  void _drawHair(
      Canvas canvas, double cx, double headCY, double headW, double headH) {
    final tilt = headTiltT * 0.012;
    canvas.save();
    canvas.translate(cx, headCY);
    canvas.rotate(tilt);
    canvas.translate(-cx, -headCY);

    // Main volume — natural side-swept style
    final mainPath = Path()
      ..moveTo(cx - headW * 0.52, headCY + headH * 0.06)
      ..cubicTo(
          cx - headW * 0.58, headCY - headH * 0.25,
          cx - headW * 0.55, headCY - headH * 0.55,
          cx - headW * 0.1, headCY - headH * 0.6)
      ..cubicTo(
          cx + headW * 0.25, headCY - headH * 0.68,
          cx + headW * 0.52, headCY - headH * 0.58,
          cx + headW * 0.55, headCY - headH * 0.35)
      ..cubicTo(
          cx + headW * 0.58, headCY - headH * 0.15,
          cx + headW * 0.56, headCY + headH * 0.0,
          cx + headW * 0.52, headCY + headH * 0.06)
      // Along hairline
      ..quadraticBezierTo(
          cx + headW * 0.45, headCY - headH * 0.12,
          cx + headW * 0.25, headCY - headH * 0.22)
      ..quadraticBezierTo(
          cx, headCY - headH * 0.3,
          cx - headW * 0.25, headCY - headH * 0.22)
      ..quadraticBezierTo(
          cx - headW * 0.45, headCY - headH * 0.12,
          cx - headW * 0.52, headCY + headH * 0.06)
      ..close();

    // Multi-layer hair gradient
    canvas.drawPath(
      mainPath,
      Paint()
        ..shader = LinearGradient(
          begin: const Alignment(-0.3, -1.0),
          end: const Alignment(0.3, 1.0),
          colors: [_hairHighlight, _hairBase, _hairDeep, _hairBase],
          stops: const [0.0, 0.35, 0.7, 1.0],
        ).createShader(Rect.fromCenter(
            center: Offset(cx, headCY - headH * 0.25),
            width: headW * 1.2,
            height: headH * 0.7)),
    );

    // Side hair volume
    for (final side in [-1.0, 1.0]) {
      final sidePath = Path()
        ..moveTo(cx + side * headW * 0.5, headCY - headH * 0.15)
        ..quadraticBezierTo(
          cx + side * headW * 0.58,
          headCY + headH * 0.1,
          cx + side * headW * 0.45,
          headCY + headH * 0.2,
        )
        ..quadraticBezierTo(
          cx + side * headW * 0.52,
          headCY + headH * 0.08,
          cx + side * headW * 0.52,
          headCY - headH * 0.05,
        )
        ..close();
      canvas.drawPath(sidePath, Paint()..color = _hairBase);
    }

    // Swept fringe/bangs
    final bangPath = Path()
      ..moveTo(cx - headW * 0.4, headCY - headH * 0.32)
      ..cubicTo(
          cx - headW * 0.15, headCY - headH * 0.22,
          cx + headW * 0.15, headCY - headH * 0.28,
          cx + headW * 0.35, headCY - headH * 0.2)
      ..quadraticBezierTo(
          cx + headW * 0.42, headCY - headH * 0.35,
          cx + headW * 0.25, headCY - headH * 0.48)
      ..cubicTo(
          cx + headW * 0.05, headCY - headH * 0.55,
          cx - headW * 0.2, headCY - headH * 0.5,
          cx - headW * 0.4, headCY - headH * 0.32)
      ..close();
    canvas.drawPath(
      bangPath,
      Paint()..color = Color.lerp(_hairBase, _hairHighlight, 0.3)!,
    );

    // State-reactive colored streaks (subtle)
    final streakPaint = Paint()
      ..color = _accent.withValues(alpha: 0.35 * glowT)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    // Left streak
    final leftStreak = Path()
      ..moveTo(cx - headW * 0.25, headCY - headH * 0.5)
      ..cubicTo(
          cx - headW * 0.32, headCY - headH * 0.35,
          cx - headW * 0.38, headCY - headH * 0.15,
          cx - headW * 0.35, headCY + headH * 0.02);
    canvas.drawPath(leftStreak, streakPaint);

    // Right streak
    final rightStreak = Path()
      ..moveTo(cx + headW * 0.18, headCY - headH * 0.52)
      ..cubicTo(
          cx + headW * 0.28, headCY - headH * 0.38,
          cx + headW * 0.35, headCY - headH * 0.2,
          cx + headW * 0.32, headCY + headH * 0.0);
    canvas.drawPath(rightStreak, streakPaint);

    // Hair shine highlights — natural specular
    final shinePath = Path()
      ..moveTo(cx - headW * 0.12, headCY - headH * 0.48)
      ..quadraticBezierTo(
          cx + headW * 0.05, headCY - headH * 0.52,
          cx + headW * 0.2, headCY - headH * 0.46);
    canvas.drawPath(
      shinePath,
      Paint()
        ..color = const Color(0x18FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // Secondary shine
    final shine2 = Path()
      ..moveTo(cx - headW * 0.08, headCY - headH * 0.44)
      ..quadraticBezierTo(
          cx + headW * 0.08, headCY - headH * 0.48,
          cx + headW * 0.22, headCY - headH * 0.42);
    canvas.drawPath(
      shine2,
      Paint()
        ..color = const Color(0x0CFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );

    // Individual hair strand details
    for (int i = 0; i < 5; i++) {
      final startX = cx + (i - 2) * headW * 0.12;
      final strandPath = Path()
        ..moveTo(startX, headCY - headH * 0.45 - i * headH * 0.015)
        ..quadraticBezierTo(
            startX + headW * 0.05, headCY - headH * 0.32,
            startX + headW * 0.02, headCY - headH * 0.2);
      canvas.drawPath(
        strandPath,
        Paint()
          ..color = const Color(0x08FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5,
      );
    }

    canvas.restore();
  }

  // ── Face — realistic proportions ───────────────────────────────

  void _drawFace(
      Canvas canvas, double cx, double headCY, double headW, double headH) {
    final tilt = headTiltT * 0.012;
    canvas.save();
    canvas.translate(cx, headCY);
    canvas.rotate(tilt);
    canvas.translate(-cx, -headCY);

    final eyeY = headCY - headH * 0.02;
    final eyeSpacing = headW * 0.18;

    _drawEye(canvas, cx - eyeSpacing, eyeY, headW, headH, isLeft: true);
    _drawEye(canvas, cx + eyeSpacing, eyeY, headW, headH, isLeft: false);
    _drawEyebrows(canvas, cx, eyeY, headW, headH, eyeSpacing);
    _drawNose(canvas, cx, headCY, headW, headH);
    _drawMouth(canvas, cx, headCY + headH * 0.28, headW, headH);
    _drawCheeks(canvas, cx, headCY, headW, headH);
    _drawSweat(canvas, cx, headCY, headW, headH);

    canvas.restore();
  }

  // ── Eye — realistic almond-shaped with detailed anatomy ────────

  void _drawEye(Canvas canvas, double ex, double ey, double headW,
      double headH, {required bool isLeft}) {
    final ew = headW * 0.2;
    final fullEH = headH * 0.1;
    final eh = (fullEH * blinkT).clamp(1.5, fullEH);

    // Eye socket shadow
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(ex, ey - headH * 0.01), width: ew * 1.4, height: eh * 1.8),
      Paint()..color = _skinShadow.withValues(alpha: 0.08),
    );

    if (blinkT <= 0.15) {
      // Closed eye — just a line with eyelashes
      canvas.drawLine(
        Offset(ex - ew * 0.5, ey),
        Offset(ex + ew * 0.5, ey),
        Paint()
          ..color = const Color(0xFF1A1020)
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
      return;
    }

    // Almond-shaped eye path
    final eyePath = Path()
      ..moveTo(ex - ew * 0.5, ey)
      ..quadraticBezierTo(ex - ew * 0.15, ey - eh * 0.85, ex + ew * 0.08, ey - eh * 0.6)
      ..quadraticBezierTo(ex + ew * 0.35, ey - eh * 0.4, ex + ew * 0.5, ey)
      ..quadraticBezierTo(ex + ew * 0.15, ey + eh * 0.7, ex - ew * 0.08, ey + eh * 0.5)
      ..quadraticBezierTo(ex - ew * 0.35, ey + eh * 0.3, ex - ew * 0.5, ey)
      ..close();

    // Sclera with very subtle vein tint
    canvas.save();
    canvas.clipPath(eyePath);
    canvas.drawRect(
      Rect.fromCenter(center: Offset(ex, ey), width: ew * 2, height: eh * 2),
      Paint()..color = const Color(0xFFF8F5F0),
    );

    // Iris
    final irisR = ew * 0.32;
    double pupilDx = 0;
    double pupilDy = 0;
    if (emotion == EmotionState.anxious) {
      pupilDx = isLeft ? -headW * 0.012 : -headW * 0.012;
    } else if (emotion == EmotionState.sad) {
      pupilDx = isLeft ? headW * 0.008 : -headW * 0.008;
      pupilDy = headH * 0.008;
    } else if (emotion == EmotionState.happy) {
      pupilDy = -headH * 0.003;
    }

    final irisCenter = Offset(ex + pupilDx, ey + pupilDy);

    // Iris — multi-ring realistic gradient
    canvas.drawCircle(
      irisCenter,
      irisR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Color.lerp(const Color(0xFF6B4A2E), _accent, 0.12)!,
            const Color(0xFF5A3D20),
            const Color(0xFF3E2818),
            const Color(0xFF2A1A10),
          ],
          stops: const [0.0, 0.35, 0.65, 1.0],
        ).createShader(
            Rect.fromCircle(center: irisCenter, radius: irisR)),
    );

    // Iris fibers (limbal ring + patterns)
    canvas.drawCircle(
      irisCenter,
      irisR,
      Paint()
        ..color = const Color(0xFF1A1008)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Pupil — responds to stress (dilates)
    final pupilScale = state == AvatarState.overloadCritical
        ? 0.55
        : state == AvatarState.stressedHigh
            ? 0.5
            : 0.4;
    canvas.drawCircle(
      irisCenter,
      irisR * pupilScale,
      Paint()..color = const Color(0xFF050508),
    );

    // Main catchlight (key light reflection)
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(ex + pupilDx - irisR * 0.25, ey + pupilDy - irisR * 0.3),
        width: irisR * 0.35,
        height: irisR * 0.28,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.88),
    );

    // Secondary catchlight
    canvas.drawCircle(
      Offset(ex + pupilDx + irisR * 0.2, ey + pupilDy + irisR * 0.18),
      irisR * 0.08,
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );

    canvas.restore();

    // Eye outline
    canvas.drawPath(
      eyePath,
      Paint()
        ..color = const Color(0xFF1A1020)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Upper eyelid fold — realistic crease
    final foldPath = Path()
      ..moveTo(ex - ew * 0.42, ey - eh * 0.1)
      ..quadraticBezierTo(ex, ey - eh * 1.15, ex + ew * 0.42, ey - eh * 0.1);
    canvas.drawPath(
      foldPath,
      Paint()
        ..color = _skinShadow.withValues(alpha: 0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..strokeCap = StrokeCap.round,
    );

    // Upper lash line (thicker than lower)
    final upperLash = Path()
      ..moveTo(ex - ew * 0.48, ey + eh * 0.05)
      ..quadraticBezierTo(ex - ew * 0.1, ey - eh * 0.82, ex + ew * 0.12, ey - eh * 0.55)
      ..quadraticBezierTo(ex + ew * 0.35, ey - eh * 0.35, ex + ew * 0.5, ey - eh * 0.02);
    canvas.drawPath(
      upperLash,
      Paint()
        ..color = const Color(0xFF0D0810)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    // Lower lash hint
    final lowerLash = Path()
      ..moveTo(ex - ew * 0.35, ey + eh * 0.18)
      ..quadraticBezierTo(ex + ew * 0.05, ey + eh * 0.55, ex + ew * 0.38, ey + eh * 0.12);
    canvas.drawPath(
      lowerLash,
      Paint()
        ..color = const Color(0x35000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6,
    );

    // Squint for stress
    if (state == AvatarState.stressedHigh ||
        state == AvatarState.overloadCritical) {
      canvas.drawLine(
        Offset(ex - ew * 0.45, ey - eh * 0.3),
        Offset(ex + ew * 0.45, ey - eh * 0.3),
        Paint()
          ..color = _skinMid
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  // ── Eyebrows — natural, thick with gradient ────────────────────

  void _drawEyebrows(Canvas canvas, double cx, double eyeY, double headW,
      double headH, double eyeSpacing) {
    final browY = eyeY - headH * 0.1;
    double tiltAngle = 0;
    double thickness = 2.5;

    if (emotion == EmotionState.anxious ||
        state == AvatarState.anxiousModerate) {
      tiltAngle = 0.14;
    } else if (emotion == EmotionState.stressed ||
        state == AvatarState.stressedHigh) {
      tiltAngle = 0.22;
    } else if (state == AvatarState.overloadCritical) {
      tiltAngle = 0.3;
      thickness = 3.0;
    } else if (emotion == EmotionState.happy) {
      tiltAngle = -0.06;
    } else if (emotion == EmotionState.sad) {
      tiltAngle = 0.1;
    }

    final browLen = headW * 0.16;

    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(cx + side * eyeSpacing, browY);
      canvas.rotate(side * -tiltAngle);

      // Natural brow shape — tapered, thicker in center
      final browPath = Path()
        ..moveTo(-browLen * 1.1, thickness * 0.2)
        ..quadraticBezierTo(-browLen * 0.5, -thickness * 0.6, 0, -thickness * 0.4)
        ..quadraticBezierTo(browLen * 0.5, -thickness * 0.3, browLen, thickness * 0.15)
        ..quadraticBezierTo(browLen * 0.5, thickness * 0.5, 0, thickness * 0.3)
        ..quadraticBezierTo(-browLen * 0.5, thickness * 0.2, -browLen * 1.1, thickness * 0.2)
        ..close();

      canvas.drawPath(
        browPath,
        Paint()
          ..shader = LinearGradient(
            colors: [
              _hairBase.withValues(alpha: 0.6),
              _hairBase,
              _hairBase.withValues(alpha: 0.5),
            ],
            stops: const [0.0, 0.4, 1.0],
          ).createShader(Rect.fromLTWH(-browLen * 1.1, -thickness, browLen * 2.2, thickness * 2)),
      );

      // Individual brow hair strokes
      for (int i = 0; i < 4; i++) {
        final x = -browLen * 0.7 + i * browLen * 0.45;
        canvas.drawLine(
          Offset(x, thickness * 0.1),
          Offset(x + browLen * 0.12, -thickness * 0.2),
          Paint()
            ..color = _hairHighlight.withValues(alpha: 0.3)
            ..strokeWidth = 0.5
            ..strokeCap = StrokeCap.round,
        );
      }

      canvas.restore();
    }
  }

  // ── Nose — anatomical with 3D form ─────────────────────────────

  void _drawNose(
      Canvas canvas, double cx, double headCY, double headW, double headH) {
    final noseTop = headCY + headH * 0.0;
    final noseTip = headCY + headH * 0.18;
    final noseW = headW * 0.12;

    // Nose bridge shadow
    final bridgePath = Path()
      ..moveTo(cx - noseW * 0.25, noseTop)
      ..quadraticBezierTo(cx - noseW * 0.3, noseTip - headH * 0.04,
          cx - noseW * 0.6, noseTip)
      ..quadraticBezierTo(cx, noseTip + headH * 0.03,
          cx + noseW * 0.6, noseTip)
      ..quadraticBezierTo(cx + noseW * 0.3, noseTip - headH * 0.04,
          cx + noseW * 0.25, noseTop);

    canvas.drawPath(
      bridgePath,
      Paint()
        ..color = _skinShadow.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );

    // Nostrils
    for (final side in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + side * noseW * 0.35, noseTip + headH * 0.01),
          width: noseW * 0.25,
          height: headH * 0.025,
        ),
        Paint()..color = _skinDeepShadow.withValues(alpha: 0.25),
      );
    }

    // Nose tip highlight
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - noseW * 0.08, noseTip - headH * 0.015),
        width: noseW * 0.3,
        height: headH * 0.025,
      ),
      Paint()..color = const Color(0x0AFFFFFF),
    );

    // Bridge highlight
    canvas.drawLine(
      Offset(cx + noseW * 0.05, noseTop + headH * 0.02),
      Offset(cx, noseTip - headH * 0.03),
      Paint()
        ..color = const Color(0x08FFFFFF)
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
  }

  // ── Mouth — realistic lip anatomy ──────────────────────────────

  void _drawMouth(
      Canvas canvas, double cx, double my, double headW, double headH) {
    final mw = headW * 0.18;
    final lipH = headH * 0.04;

    switch (emotion) {
      case EmotionState.happy:
        // Natural smile with upper/lower lip definition
        final upperLipPath = Path()
          ..moveTo(cx - mw, my)
          // Cupid's bow
          ..quadraticBezierTo(cx - mw * 0.35, my - lipH * 0.3, cx, my - lipH * 0.5)
          ..quadraticBezierTo(cx + mw * 0.35, my - lipH * 0.3, cx + mw, my);

        final lowerLipPath = Path()
          ..moveTo(cx - mw, my)
          ..quadraticBezierTo(cx, my + lipH * 2.5, cx + mw, my);

        // Fill lips
        final fullLip = Path.from(upperLipPath);
        fullLip.quadraticBezierTo(cx, my + lipH * 2.5, cx - mw, my);
        fullLip.close();

        canvas.drawPath(fullLip, Paint()..color = _lipBase);

        // Teeth showing through smile
        final teethPath = Path()
          ..moveTo(cx - mw * 0.6, my + lipH * 0.2)
          ..quadraticBezierTo(cx, my + lipH * 1.2, cx + mw * 0.6, my + lipH * 0.2)
          ..lineTo(cx + mw * 0.6, my)
          ..lineTo(cx - mw * 0.6, my)
          ..close();
        canvas.drawPath(teethPath, Paint()..color = const Color(0xFFF5F0EB));

        // Lip line
        canvas.drawPath(
          upperLipPath,
          Paint()
            ..color = _lipDark
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0
            ..strokeCap = StrokeCap.round,
        );

        // Lower lip highlight
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(cx, my + lipH * 1.3),
            width: mw * 0.8,
            height: lipH * 1.2,
          ),
          0.3,
          math.pi - 0.6,
          false,
          Paint()
            ..color = const Color(0x15FFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );

      case EmotionState.sad:
        // Subtle downturned mouth
        final upperLip = Path()
          ..moveTo(cx - mw * 0.8, my + lipH * 0.3)
          ..quadraticBezierTo(cx - mw * 0.2, my - lipH * 0.2, cx, my - lipH * 0.15)
          ..quadraticBezierTo(cx + mw * 0.2, my - lipH * 0.2, cx + mw * 0.8, my + lipH * 0.3);

        final lowerLip = Path()
          ..moveTo(cx - mw * 0.8, my + lipH * 0.3)
          ..quadraticBezierTo(cx, my + lipH * 0.8, cx + mw * 0.8, my + lipH * 0.3);

        final fullLip = Path.from(upperLip);
        fullLip.quadraticBezierTo(cx, my + lipH * 0.8, cx - mw * 0.8, my + lipH * 0.3);
        fullLip.close();

        canvas.drawPath(fullLip, Paint()..color = _lipBase.withValues(alpha: 0.8));
        canvas.drawPath(
          upperLip,
          Paint()
            ..color = _lipDark
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0
            ..strokeCap = StrokeCap.round,
        );

      case EmotionState.anxious:
        // Slightly parted, tense
        final upperLip = Path()
          ..moveTo(cx - mw * 0.6, my)
          ..quadraticBezierTo(cx, my - lipH * 0.3, cx + mw * 0.6, my);
        final lowerLip = Path()
          ..moveTo(cx - mw * 0.6, my + lipH * 0.6)
          ..quadraticBezierTo(cx, my + lipH * 1.2, cx + mw * 0.6, my + lipH * 0.6);

        canvas.drawPath(upperLip, Paint()
          ..color = _lipBase
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round);
        canvas.drawPath(lowerLip, Paint()
          ..color = _lipBase.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round);

        // Gap between lips — teeth hint
        canvas.drawLine(
          Offset(cx - mw * 0.25, my + lipH * 0.25),
          Offset(cx + mw * 0.25, my + lipH * 0.25),
          Paint()
            ..color = const Color(0xFFF5F0EB)
            ..strokeWidth = 1.0,
        );

      case EmotionState.stressed:
        // Tight grimace
        final lipPath = Path()
          ..moveTo(cx - mw * 0.9, my + lipH * 0.15)
          ..quadraticBezierTo(cx, my - lipH * 0.15, cx + mw * 0.9, my + lipH * 0.15);
        canvas.drawPath(
          lipPath,
          Paint()
            ..color = _lipDark
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round,
        );

        // Lower lip pressed
        final lowerLip = Path()
          ..moveTo(cx - mw * 0.7, my + lipH * 0.25)
          ..quadraticBezierTo(cx, my + lipH * 0.7, cx + mw * 0.7, my + lipH * 0.25);
        canvas.drawPath(
          lowerLip,
          Paint()
            ..color = _lipBase.withValues(alpha: 0.5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );

      case EmotionState.neutral:
        // Relaxed, natural closed mouth
        final upperLip = Path()
          ..moveTo(cx - mw * 0.65, my)
          ..quadraticBezierTo(cx - mw * 0.15, my - lipH * 0.25, cx, my - lipH * 0.3)
          ..quadraticBezierTo(cx + mw * 0.15, my - lipH * 0.25, cx + mw * 0.65, my);

        final lowerLip = Path()
          ..moveTo(cx - mw * 0.65, my)
          ..quadraticBezierTo(cx, my + lipH * 1.0, cx + mw * 0.65, my);

        final fullLip = Path.from(upperLip);
        fullLip.quadraticBezierTo(cx, my + lipH * 1.0, cx - mw * 0.65, my);
        fullLip.close();

        canvas.drawPath(fullLip, Paint()..color = _lipBase.withValues(alpha: 0.7));

        // Lip line
        canvas.drawLine(
          Offset(cx - mw * 0.55, my),
          Offset(cx + mw * 0.55, my),
          Paint()
            ..color = _lipDark.withValues(alpha: 0.5)
            ..strokeWidth = 0.8
            ..strokeCap = StrokeCap.round,
        );

        // Lower lip highlight
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, my + lipH * 0.5),
            width: mw * 0.5,
            height: lipH * 0.4,
          ),
          Paint()..color = const Color(0x0AFFFFFF),
        );
    }

    // Philtrum (groove above upper lip)
    canvas.drawLine(
      Offset(cx, my - headH * 0.08),
      Offset(cx, my - headH * 0.015),
      Paint()
        ..color = _skinShadow.withValues(alpha: 0.08)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
  }

  // ── Cheek blush ────────────────────────────────────────────────

  void _drawCheeks(
      Canvas canvas, double cx, double headCY, double headW, double headH) {
    if (emotion == EmotionState.happy || state == AvatarState.calmHappy) {
      for (final side in [-1.0, 1.0]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx + side * headW * 0.32, headCY + headH * 0.14),
            width: headW * 0.14,
            height: headH * 0.06,
          ),
          Paint()..color = const Color(0x20FF8A9E),
        );
      }
    }

    // Stress flush
    if (state == AvatarState.stressedHigh ||
        state == AvatarState.overloadCritical) {
      for (final side in [-1.0, 1.0]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx + side * headW * 0.3, headCY + headH * 0.12),
            width: headW * 0.12,
            height: headH * 0.05,
          ),
          Paint()..color = const Color(0x12FF5555),
        );
      }
    }
  }

  // ── Sweat drop (animated) ──────────────────────────────────────

  void _drawSweat(
      Canvas canvas, double cx, double headCY, double headW, double headH) {
    if (state == AvatarState.stressedHigh ||
        state == AvatarState.overloadCritical) {
      final sx = cx + headW * 0.42;
      final sy = headCY - headH * 0.08 + breathT * headH * 0.12;

      // Teardrop shape
      final sweatPath = Path()
        ..moveTo(sx, sy - headH * 0.06)
        ..quadraticBezierTo(sx + headW * 0.04, sy, sx, sy + headH * 0.035)
        ..quadraticBezierTo(sx - headW * 0.04, sy, sx, sy - headH * 0.06);
      canvas.drawPath(
        sweatPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFB8E4F8),
              const Color(0xFF7CC4E8),
            ],
          ).createShader(Rect.fromCenter(
              center: Offset(sx, sy), width: headW * 0.08, height: headH * 0.1)),
      );

      // Shine
      canvas.drawCircle(
        Offset(sx - headW * 0.008, sy - headH * 0.028),
        headH * 0.01,
        Paint()..color = Colors.white.withValues(alpha: 0.8),
      );
    }
  }

  // ── Smart Glasses — refined design ─────────────────────────────

  void _drawGlasses(
      Canvas canvas, double cx, double headCY, double headW, double headH) {
    final tilt = headTiltT * 0.012;
    canvas.save();
    canvas.translate(cx, headCY);
    canvas.rotate(tilt);
    canvas.translate(-cx, -headCY);

    final glassY = headCY - headH * 0.02;
    final lensW = headW * 0.22;
    final lensH = headH * 0.1;
    final spacing = headW * 0.18;
    final bridgeW = headW * 0.06;

    // Bridge
    canvas.drawLine(
      Offset(cx - bridgeW, glassY),
      Offset(cx + bridgeW, glassY),
      Paint()
        ..color = const Color(0xFF2A2A3E)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    // Temple arms
    for (final side in [-1.0, 1.0]) {
      canvas.drawLine(
        Offset(cx + side * (spacing + lensW * 0.5), glassY),
        Offset(cx + side * headW * 0.5, glassY + headH * 0.02),
        Paint()
          ..color = const Color(0xFF2A2A3E)
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
    }

    for (final side in [-1.0, 1.0]) {
      final lensCX = cx + side * spacing;

      // Lens shape — more rectangular/modern
      final lensRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(lensCX, glassY), width: lensW, height: lensH),
        Radius.circular(lensH * 0.3),
      );

      // Dark lens with gradient
      canvas.drawRRect(
        lensRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xDD1A1A2E),
              const Color(0xBB1A1A2E),
            ],
          ).createShader(Rect.fromCenter(
              center: Offset(lensCX, glassY), width: lensW, height: lensH)),
      );

      // State glow on lens
      canvas.drawRRect(
        lensRect,
        Paint()..color = _accent.withValues(alpha: 0.1 * glowT),
      );

      // Frame
      canvas.drawRRect(
        lensRect,
        Paint()
          ..color = Color.lerp(
              const Color(0xFF3A3A4E), _accent, 0.25 * glowT)!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );

      // Lens reflection
      final reflectPath = Path()
        ..moveTo(lensCX - lensW * 0.2, glassY - lensH * 0.25)
        ..quadraticBezierTo(
            lensCX, glassY - lensH * 0.35,
            lensCX + lensW * 0.15, glassY - lensH * 0.2);
      canvas.drawPath(
        reflectPath,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..strokeCap = StrokeCap.round,
      );
    }

    canvas.restore();
  }

  // ── Rim light — simulated back/edge lighting for 3D pop ────────

  void _drawRimLight(Canvas canvas, double cx, double headCY, double headW,
      double headH, double shoulderY, double hipY, double shoulderW) {
    final rimColor = _accent.withValues(alpha: 0.08 * glowT);
    final rimPaint = Paint()
      ..color = rimColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    // Head rim (right side — backlit)
    final headRimPath = Path()
      ..moveTo(cx + headW * 0.42, headCY - headH * 0.35)
      ..quadraticBezierTo(
          cx + headW * 0.52, headCY, cx + headW * 0.4, headCY + headH * 0.3);
    canvas.drawPath(headRimPath, rimPaint);

    // Shoulder rim
    canvas.drawLine(
      Offset(cx + shoulderW * 0.48, shoulderY + headH * 0.05),
      Offset(cx + shoulderW * 0.4, shoulderY + headH * 0.5),
      rimPaint,
    );

    // Opposite side — subtle fill light rim
    final fillRim = Paint()
      ..color = const Color(0x06FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    final leftRimPath = Path()
      ..moveTo(cx - headW * 0.42, headCY - headH * 0.3)
      ..quadraticBezierTo(
          cx - headW * 0.5, headCY, cx - headW * 0.38, headCY + headH * 0.25);
    canvas.drawPath(leftRimPath, fillRim);
  }

  // ── Stress effects ─────────────────────────────────────────────

  void _drawStressEffects(
      Canvas canvas, double cx, double headCY, double headW, double headH) {
    final linePaint = Paint()
      ..color = _accent.withValues(alpha: 0.3 * glowT)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Subtle radiating stress lines
    for (int i = 0; i < 6; i++) {
      final angle = -math.pi * 0.5 + i * math.pi * 0.2;
      final inner = headW * 0.58;
      final outer = headW * 0.68 + breathT * headW * 0.05;
      canvas.drawLine(
        Offset(cx + inner * math.cos(angle),
            headCY + inner * math.sin(angle)),
        Offset(cx + outer * math.cos(angle),
            headCY + outer * math.sin(angle)),
        linePaint,
      );
    }

    // Overload: electric crackle
    if (state == AvatarState.overloadCritical) {
      final crackle = Paint()
        ..color = _accent.withValues(alpha: 0.25 * glowT)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8;

      for (int i = 0; i < 3; i++) {
        final angle = -math.pi * 0.25 + i * math.pi * 0.4;
        final r1 = headW * 0.7;
        final r2 = headW * 0.78;
        final mid = headW * 0.74;
        canvas.drawLine(
          Offset(cx + r1 * math.cos(angle),
              headCY + r1 * math.sin(angle)),
          Offset(cx + mid * math.cos(angle + 0.1),
              headCY + mid * math.sin(angle + 0.1)),
          crackle,
        );
        canvas.drawLine(
          Offset(cx + mid * math.cos(angle + 0.1),
              headCY + mid * math.sin(angle + 0.1)),
          Offset(cx + r2 * math.cos(angle - 0.05),
              headCY + r2 * math.sin(angle - 0.05)),
          crackle,
        );
      }
    }
  }

  // ── Repaint check ──────────────────────────────────────────────

  @override
  bool shouldRepaint(covariant _HumanCharacterPainter old) =>
      old.state != state ||
      old.emotion != emotion ||
      old.breathT != breathT ||
      old.blinkT != blinkT ||
      old.glowT != glowT ||
      old.swayT != swayT ||
      old.armSwayT != armSwayT ||
      old.headTiltT != headTiltT ||
      old.weightShiftT != weightShiftT;
}

// ── Helper widgets ──────────────────────────────────────────────

class _AnimatedGlow extends AnimatedWidget {
  final double size;
  final AvatarState state;
  final Animation<double> glowAnim;

  const _AnimatedGlow({
    required super.listenable,
    required this.size,
    required this.state,
    required this.glowAnim,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: state.glowColor
                .withValues(alpha: 0.25 * glowAnim.value),
            blurRadius: state.glowSpread * glowAnim.value,
            spreadRadius: 4,
          ),
        ],
      ),
    );
  }
}

class _AnimatedMerge extends AnimatedWidget {
  final Widget Function(BuildContext context, Widget? child) builder;

  const _AnimatedMerge({
    required super.listenable,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) => builder(context, null);
}
