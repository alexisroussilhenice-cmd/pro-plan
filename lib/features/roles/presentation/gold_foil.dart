import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../../core/shaders/shader_library.dart';

/// Holographic gold sheen laid over a card; the light follows [tilt].
///
/// Draws nothing where shaders are unavailable.
class GoldFoil extends StatefulWidget {
  const GoldFoil({super.key, required this.tilt, required this.intensity});

  /// Card tilt, each axis in [-1, 1].
  final Offset tilt;

  /// 0 = invisible, 1 = full sheen.
  final double intensity;

  @override
  State<GoldFoil> createState() => _GoldFoilState();
}

class _GoldFoilState extends State<GoldFoil>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _time = ValueNotifier(0);
  late final Ticker _ticker = createTicker(
    (elapsed) => _time.value = elapsed.inMilliseconds / 1000,
  );
  ui.FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    ShaderLibrary.load(AppShader.goldFoil).then((program) {
      if (!mounted || program == null) return;
      setState(() => _shader = program.fragmentShader());
    });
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
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shader = _shader;
    if (shader == null) return const SizedBox.expand();
    return IgnorePointer(
      child: CustomPaint(
        painter: _GoldFoilPainter(
          shader: shader,
          time: _time,
          tilt: widget.tilt,
          intensity: widget.intensity,
        ),
      ),
    );
  }
}

class _GoldFoilPainter extends CustomPainter {
  _GoldFoilPainter({
    required this.shader,
    required this.time,
    required this.tilt,
    required this.intensity,
  }) : super(repaint: time);

  final ui.FragmentShader shader;
  final ValueNotifier<double> time;
  final Offset tilt;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, tilt.dx)
      ..setFloat(3, tilt.dy)
      ..setFloat(4, time.value)
      ..setFloat(5, intensity);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = shader
        ..blendMode = BlendMode.plus,
    );
  }

  @override
  bool shouldRepaint(_GoldFoilPainter old) =>
      old.tilt != tilt || old.intensity != intensity || old.shader != shader;
}
