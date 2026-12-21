import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// The 3D campfire, pre-rendered into two seamless flipbooks (full and
/// low flames) of 24 frames, played at 14 frames per second.
///
/// The hearth sits at 78% of the height: place the widget so that point
/// is on the centre of the circle.
class Campfire extends StatefulWidget {
  const Campfire({super.key, this.low = false});

  /// Smaller flames: used by day and while the wolves hunt.
  final bool low;

  /// Width / height of one frame.
  static const double aspectRatio = 2 / 3;

  /// Vertical position of the hearth, from the top.
  static const double hearth = 0.78;

  @override
  State<Campfire> createState() => _CampfireState();
}

class _CampfireState extends State<Campfire>
    with SingleTickerProviderStateMixin {
  static const _frames = 24, _cols = 6, _fps = 14;

  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _frames * 1000 ~/ _fps),
  )..repeat();

  ui.Image? _hi, _lo;
  final List<ImageStream> _streams = [];
  final List<ImageStreamListener> _listeners = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_streams.isNotEmpty) return;
    _watch('assets/fire/fire-hi.webp', (img) => _hi = img);
    _watch('assets/fire/fire-lo.webp', (img) => _lo = img);
  }

  void _watch(String asset, void Function(ui.Image) store) {
    final stream = AssetImage(asset)
        .resolve(createLocalImageConfiguration(context));
    final listener = ImageStreamListener((info, _) {
      if (mounted) setState(() => store(info.image));
    });
    stream.addListener(listener);
    _streams.add(stream);
    _listeners.add(listener);
  }

  @override
  void dispose() {
    for (var i = 0; i < _streams.length; i++) {
      _streams[i].removeListener(_listeners[i]);
    }
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: Campfire.aspectRatio,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: widget.low ? 1 : 0),
        duration: const Duration(milliseconds: 1600),
        curve: Curves.easeInOutCubic,
        builder: (context, low, _) => CustomPaint(
          painter: _FlipbookPainter(clock: _clock, hi: _hi, lo: _lo, low: low),
        ),
      ),
    );
  }

  static int frameAt(double t) => (t * _frames).floor() % _frames;
  static Rect source(ui.Image sheet, int frame) {
    final w = sheet.width / _cols, h = sheet.height / (_frames / _cols);
    return Rect.fromLTWH((frame % _cols) * w, (frame ~/ _cols) * h, w, h);
  }
}

class _FlipbookPainter extends CustomPainter {
  _FlipbookPainter({
    required this.clock,
    required this.hi,
    required this.lo,
    required this.low,
  }) : super(repaint: clock);

  final Animation<double> clock;
  final ui.Image? hi, lo;
  final double low;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = _CampfireState.frameAt(clock.value);
    final dst = Offset.zero & size;
    void draw(ui.Image? sheet, double opacity) {
      if (sheet == null || opacity <= 0) return;
      canvas.drawImageRect(
        sheet,
        _CampfireState.source(sheet, frame),
        dst,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(255, 255, 255, opacity),
      );
    }

    draw(hi, 1 - low);
    draw(lo, low);
  }

  @override
  bool shouldRepaint(_FlipbookPainter old) =>
      old.hi != hi || old.lo != lo || old.low != low;
}
