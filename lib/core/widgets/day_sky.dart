import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Warm morning sky with a slowly turning sun: the moon of the night,
/// risen as a sun.
class DaySky extends StatefulWidget {
  const DaySky({super.key, this.child});

  final Widget? child;

  @override
  State<DaySky> createState() => _DaySkyState();
}

class _DaySkyState extends State<DaySky> with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..repeat();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _DayPainter(_spin), child: widget.child);
  }
}

class _DayPainter extends CustomPainter {
  _DayPainter(this.spin) : super(repaint: spin);

  final Animation<double> spin;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2B3B5E), Color(0xFF8A6A68), Color(0xFF3A2A2A)],
          stops: [0, 0.55, 1],
        ).createShader(rect),
    );

    // A quarter of the sun, risen in the corner, away from the titles.
    final c = Offset(size.width, 0);
    final r = size.shortestSide * 0.13;
    canvas.drawCircle(
      c,
      r * 4,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFD58A).withValues(alpha: 0.45),
            const Color(0x00FFD58A),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r * 4)),
    );

    final rays = Paint()
      ..color = const Color(0xFFFFE2A6).withValues(alpha: 0.35)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const count = 16;
    for (var i = 0; i < count; i++) {
      final a = spin.value * 2 * math.pi + i * 2 * math.pi / count;
      final long = i.isEven ? 2.1 : 1.6;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + dir * r * 1.25, c + dir * r * long, rays);
    }

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: [Color(0xFFFFF4D6), Color(0xFFFFC870), Color(0xFFE98A3A)],
          stops: [0, 0.6, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  @override
  bool shouldRepaint(_DayPainter old) => false;
}
