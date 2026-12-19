import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../shaders/shader_library.dart';
import '../theme/app_colors.dart';

/// Animated night sky (halo, stars, drifting mist) drawn on the GPU.
///
/// Repaints only its own layer each frame: the widgets above it are not
/// rebuilt. Freezes when the system asks to reduce motion.
class NightSky extends StatefulWidget {
  const NightSky({super.key, this.mistDensity = 0, this.child});

  /// 0 = calm night, 1 = thick mist. Changes are animated.
  final double mistDensity;

  final Widget? child;

  @override
  State<NightSky> createState() => _NightSkyState();
}

class _NightSkyState extends State<NightSky>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<double> _time = ValueNotifier(0);
  late final Ticker _ticker = createTicker(_onTick);
  ui.FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    ShaderLibrary.load(AppShader.nightMist).then((program) {
      if (!mounted || program == null) return;
      setState(() => _shader = program.fragmentShader());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion && _ticker.isActive) {
      _ticker.stop();
    } else if (!reduceMotion && !_ticker.isActive) {
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    _time.value = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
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
    return TweenAnimationBuilder<double>(
      tween: Tween(end: widget.mistDensity),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeInOutCubic,
      builder: (context, density, child) => CustomPaint(
        painter: shader == null
            ? const _FallbackSkyPainter()
            : _NightSkyPainter(shader: shader, time: _time, density: density),
        child: child,
      ),
      child: widget.child,
    );
  }
}

class _NightSkyPainter extends CustomPainter {
  _NightSkyPainter({
    required this.shader,
    required this.time,
    required this.density,
  }) : super(repaint: time);

  final ui.FragmentShader shader;
  final ValueNotifier<double> time;
  final double density;

  @override
  void paint(Canvas canvas, Size size) {
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, time.value)
      ..setFloat(3, density);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_NightSkyPainter old) =>
      old.shader != shader || old.density != density;
}

/// Static gradient used while the shader loads or where it is unsupported.
class _FallbackSkyPainter extends CustomPainter {
  const _FallbackSkyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment.topCenter,
          radius: 1.3,
          colors: [AppColors.moonHalo, AppColors.dusk, AppColors.night],
          stops: [0, 0.4, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_FallbackSkyPainter old) => false;
}
