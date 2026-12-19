import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../roles/domain/role.dart';
import '../../roles/presentation/role_card.dart';
import 'ember_field.dart';

/// A face-down card that turns over in 3D while the player keeps a finger
/// on it, and turns back as soon as they let go: the role is never left
/// visible on the table.
///
/// Moving the finger tilts the card and moves its gold sheen.
class HoldToRevealCard extends StatefulWidget {
  const HoldToRevealCard({
    super.key,
    required this.role,
    this.onFirstReveal,
    this.onRevealChanged,
  });

  final Role role;

  /// Called once, the first time the card is fully turned over.
  final VoidCallback? onFirstReveal;

  /// Called whenever the card starts or stops being shown.
  final ValueChanged<bool>? onRevealChanged;

  @override
  State<HoldToRevealCard> createState() => _HoldToRevealCardState();
}

class _HoldToRevealCardState extends State<HoldToRevealCard>
    with TickerProviderStateMixin {
  static const _flipDuration = Duration(milliseconds: 620);
  static const _tiltSpring = SpringDescription(
    mass: 1,
    stiffness: 180,
    damping: 14,
  );

  /// 0 = face down, 1 = face up.
  late final AnimationController _flip = AnimationController(
    vsync: this,
    duration: _flipDuration,
    reverseDuration: const Duration(milliseconds: 420),
  )..addListener(_onFlipTick);

  /// Gentle idle floating, so the card feels alive.
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  /// Drives the tilt back to rest with a spring.
  late final AnimationController _tiltBack = AnimationController.unbounded(
    vsync: this,
  )..addListener(_onTiltBackTick);

  final ValueNotifier<Offset> _tilt = ValueNotifier(Offset.zero);
  Offset _tiltAtRelease = Offset.zero;

  bool _pressed = false;
  bool _hapticFired = false;
  bool _everRevealed = false;

  late final Animation<double> _flipCurve = CurvedAnimation(
    parent: _flip,
    curve: Curves.easeOutBack,
    reverseCurve: Curves.easeInCubic,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    _flip.duration = reduceMotion ? Duration.zero : _flipDuration;
    if (reduceMotion) {
      _float.stop();
    } else if (!_float.isAnimating) {
      _float.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _flip.dispose();
    _float.dispose();
    _tiltBack.dispose();
    _tilt.dispose();
    super.dispose();
  }

  void _onFlipTick() {
    final value = _flip.value;
    if (_flip.status == AnimationStatus.forward &&
        value >= 0.5 &&
        !_hapticFired) {
      _hapticFired = true;
      HapticFeedback.heavyImpact();
    }
    if (value >= 1 && !_everRevealed) {
      _everRevealed = true;
      widget.onFirstReveal?.call();
    }
  }

  void _onTiltBackTick() {
    _tilt.value = _tiltAtRelease * _tiltBack.value;
  }

  void _press(Offset localPosition, Size size) {
    if (_pressed) return;
    _pressed = true;
    _hapticFired = false;
    _tiltBack.stop();
    _updateTilt(localPosition, size);
    HapticFeedback.selectionClick();
    _flip.forward();
    widget.onRevealChanged?.call(true);
  }

  void _release() {
    if (!_pressed) return;
    _pressed = false;
    _flip.reverse();
    _tiltAtRelease = _tilt.value;
    _tiltBack.animateWith(SpringSimulation(_tiltSpring, 1, 0, 0));
    widget.onRevealChanged?.call(false);
  }

  void _updateTilt(Offset localPosition, Size size) {
    final dx = (localPosition.dx / size.width) * 2 - 1;
    final dy = (localPosition.dy / size.height) * 2 - 1;
    _tilt.value = Offset(dx.clamp(-1, 1), dy.clamp(-1, 1));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return Semantics(
          button: true,
          label: 'Maintiens appuyé pour voir ton rôle',
          onTap: () {
            // Screen readers: reveal for a few seconds.
            _press(size.center(Offset.zero), size);
            Future<void>.delayed(const Duration(seconds: 4), _release);
          },
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _press(e.localPosition, size),
            onPointerMove: (e) {
              if (_pressed) _updateTilt(e.localPosition, size);
            },
            onPointerUp: (_) => _release(),
            onPointerCancel: (_) => _release(),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: _RevealAura(flip: _flip, color: widget.role.camp.band),
                ),
                Positioned.fill(
                  child: FadeTransition(
                    opacity: _flip,
                    child: EmberField(color: widget.role.camp.labelColor),
                  ),
                ),
                AnimatedBuilder(
                  animation: Listenable.merge([_flipCurve, _float, _tilt]),
                  builder: (context, _) => _buildCard(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCard() {
    final flip = _flipCurve.value;
    final angle = flip * math.pi;
    final tilt = _tilt.value;
    final floatPhase = Curves.easeInOutSine.transform(_float.value);
    final lift = math.sin(flip.clamp(0.0, 1.0) * math.pi);
    final showFace = angle > math.pi / 2;

    final transform = Matrix4.identity()
      ..setEntry(3, 2, 0.0011)
      ..translateByDouble(0, (floatPhase - 0.5) * 8 - lift * 14, 0, 1)
      ..rotateX(-tilt.dy * 0.22 + (floatPhase - 0.5) * 0.04)
      ..rotateY(angle + tilt.dx * 0.28)
      ..scaleByDouble(1 + lift * 0.06, 1 + lift * 0.06, 1, 1);

    return Transform(
      alignment: Alignment.center,
      transform: transform,
      child: showFace
          ? Transform(
              alignment: Alignment.center,
              transform: Matrix4.rotationY(math.pi),
              child: RoleCard(
                role: widget.role,
                tilt: tilt,
                foilIntensity: _flip.value,
              ),
            )
          : const CardBack(),
    );
  }
}

/// Soft halo in the colour of the role's camp, behind the card.
class _RevealAura extends StatelessWidget {
  const _RevealAura({required this.flip, required this.color});

  final Animation<double> flip;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: flip,
      builder: (context, _) {
        final t = flip.value;
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: 0.62 + 0.18 * t,
              colors: [
                Color.lerp(
                  const Color(0x33D4A955),
                  color.withValues(alpha: 0.55),
                  t,
                )!,
                color.withValues(alpha: 0),
              ],
            ),
          ),
        );
      },
    );
  }
}
