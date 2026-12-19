import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Glowing embers slowly rising around a revealed card.
///
/// Each ember's path is derived from a fixed seed and the elapsed time, so
/// nothing is allocated per frame. Hidden when the system reduces motion.
class EmberField extends StatefulWidget {
  const EmberField({super.key, required this.color, this.count = 42});

  final Color color;
  final int count;

  @override
  State<EmberField> createState() => _EmberFieldState();
}

class _EmberFieldState extends State<EmberField>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _time = ValueNotifier(0);
  late final Ticker _ticker = createTicker(
    (elapsed) => _time.value = elapsed.inMilliseconds / 1000,
  );
  late List<_Ember> _embers = _seed(widget.count);

  static List<_Ember> _seed(int count) {
    final random = math.Random(7);
    return List.generate(
      count,
      (_) => _Ember(
        x: random.nextDouble(),
        phase: random.nextDouble(),
        speed: 0.05 + random.nextDouble() * 0.09,
        sway: 0.01 + random.nextDouble() * 0.03,
        radius: 0.8 + random.nextDouble() * 2.2,
      ),
    );
  }

  @override
  void didUpdateWidget(EmberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count) _embers = _seed(widget.count);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox();
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _EmberPainter(
            embers: _embers,
            time: _time,
            color: widget.color,
          ),
        ),
      ),
    );
  }
}

class _Ember {
  const _Ember({
    required this.x,
    required this.phase,
    required this.speed,
    required this.sway,
    required this.radius,
  });

  final double x;
  final double phase;
  final double speed;
  final double sway;
  final double radius;
}

class _EmberPainter extends CustomPainter {
  _EmberPainter({required this.embers, required this.time, required this.color})
    : super(repaint: time);

  final List<_Ember> embers;
  final ValueNotifier<double> time;
  final Color color;

  final Paint _glow = Paint()
    ..blendMode = BlendMode.plus
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
  final Paint _core = Paint()..blendMode = BlendMode.plus;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    for (final ember in embers) {
      // Progress from the bottom (0) to the top (1), looping.
      final progress = (ember.phase + t * ember.speed) % 1.0;
      final y = size.height * (1.05 - progress * 1.1);
      final x =
          size.width *
          (ember.x + math.sin((t + ember.phase * 10) * 1.3) * ember.sway);
      // Fade in at the bottom, fade out near the top.
      final fade = math.sin(progress * math.pi);
      final center = Offset(x, y);
      canvas
        ..drawCircle(
          center,
          ember.radius * 2.4,
          _glow..color = color.withValues(alpha: 0.35 * fade),
        )
        ..drawCircle(
          center,
          ember.radius * 0.7,
          _core..color = const Color(0xFFFFF1D0).withValues(alpha: 0.8 * fade),
        );
    }
  }

  @override
  bool shouldRepaint(_EmberPainter old) =>
      old.color != color || old.embers != embers;
}
