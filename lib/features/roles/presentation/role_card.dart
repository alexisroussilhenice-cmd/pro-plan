import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/role.dart';
import 'gold_foil.dart';

/// Size at which cards are designed (same as the validated mock-up).
/// Cards are laid out at this size, then scaled to fit their parent, so
/// they look identical on every screen.
const Size kCardDesignSize = Size(240, 392);

/// Face of a role card: tarot-style gold frame, illustration in an arch,
/// camp, name, power and colour band.
class RoleCard extends StatelessWidget {
  const RoleCard({
    super.key,
    required this.role,
    this.tilt = Offset.zero,
    this.foilIntensity = 0,
    this.illustrationCacheWidth,
  });

  final Role role;

  /// Card tilt (each axis in [-1, 1]) that moves the gold sheen.
  final Offset tilt;

  /// Strength of the holographic sheen, 0 to 1.
  final double foilIntensity;

  /// Decodes the illustration at this width in pixels. Set it when many
  /// small cards are shown at once, to save memory.
  final int? illustrationCacheWidth;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${role.name}, ${role.camp.label}. ${role.power}',
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: kCardDesignSize.aspectRatio,
        child: FittedBox(
          child: SizedBox.fromSize(
            size: kCardDesignSize,
            child: _CardFrame(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _CardFace(
                    role: role,
                    illustrationCacheWidth: illustrationCacheWidth,
                  ),
                  if (foilIntensity > 0)
                    GoldFoil(tilt: tilt, intensity: foilIntensity),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gold outer frame shared by the face and the back of cards.
class _CardFrame extends StatelessWidget {
  const _CardFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment(-0.6, -1),
          end: Alignment(0.6, 1),
          colors: [AppColors.goldLight, AppColors.goldDark],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x8C000000),
            blurRadius: 40,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.gold),
            ),
            child: ColoredBox(color: AppColors.night, child: child),
          ),
        ),
      ),
    );
  }
}

class _CardFace extends StatelessWidget {
  const _CardFace({required this.role, this.illustrationCacheWidth});

  final Role role;
  final int? illustrationCacheWidth;

  @override
  Widget build(BuildContext context) {
    final camp = role.camp;
    return Column(
      children: [
        const SizedBox(height: 12),
        Text(
          camp.label.toUpperCase(),
          style: TextStyle(
            fontFamily: AppFonts.body,
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 2.5,
            color: camp.labelColor,
          ),
        ),
        const SizedBox(height: 8),
        _ArchedIllustration(
          asset: role.illustration,
          cacheWidth: illustrationCacheWidth,
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            role.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(
              fontFamily: AppFonts.display,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.15,
              color: AppColors.parchment,
            ),
          ),
        ),
        const SizedBox(height: 8),
        const SizedBox(
          width: 60,
          height: 1,
          child: ColoredBox(color: AppColors.gold),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              role.power,
              textAlign: TextAlign.center,
              overflow: TextOverflow.fade,
              style: const TextStyle(
                fontFamily: AppFonts.body,
                fontSize: 12,
                height: 1.4,
                color: AppColors.inkSoft,
              ),
            ),
          ),
        ),
        SizedBox(
          width: double.infinity,
          height: 10,
          child: ColoredBox(color: camp.band),
        ),
      ],
    );
  }
}

/// Illustration clipped in an arch, outlined with its own gold border.
class _ArchedIllustration extends StatelessWidget {
  const _ArchedIllustration({required this.asset, this.cacheWidth});

  static const Size _size = Size(206, 210);

  final String asset;
  final int? cacheWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox.fromSize(
      size: _size,
      child: CustomPaint(
        foregroundPainter: const _ArchBorderPainter(),
        child: ClipPath(
          clipper: const _ArchClipper(),
          child: Image.asset(
            asset,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            cacheWidth: cacheWidth,
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
          ),
        ),
      ),
    );
  }
}

Path _archPath(Size size) {
  final archHeight = size.width * 0.42;
  return Path()
    ..moveTo(0, size.height)
    ..lineTo(0, archHeight)
    ..arcToPoint(
      Offset(size.width, archHeight),
      radius: Radius.elliptical(size.width / 2, archHeight),
    )
    ..lineTo(size.width, size.height)
    ..close();
}

class _ArchClipper extends CustomClipper<Path> {
  const _ArchClipper();

  @override
  Path getClip(Size size) => _archPath(size);

  @override
  bool shouldReclip(_ArchClipper oldClipper) => false;
}

class _ArchBorderPainter extends CustomPainter {
  const _ArchBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = _archPath(size);
    // Dark inner line gives depth, then the gold border itself.
    canvas
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0x99000000),
      )
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.goldGlow, AppColors.gold, AppColors.goldDark],
          ).createShader(Offset.zero & size),
      );
  }

  @override
  bool shouldRepaint(_ArchBorderPainter oldDelegate) => false;
}

/// Back of every card: what players see before revealing their role.
class CardBack extends StatelessWidget {
  const CardBack({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Carte face cachée',
      child: AspectRatio(
        aspectRatio: kCardDesignSize.aspectRatio,
        child: FittedBox(
          child: SizedBox.fromSize(
            size: kCardDesignSize,
            child: const _CardFrame(
              child: CustomPaint(painter: _CardBackPainter()),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ornament of the card back: framed crescent moon among stars.
class _CardBackPainter extends CustomPainter {
  const _CardBackPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = size.center(Offset.zero);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          radius: 0.8,
          colors: [Color(0xFF142042), AppColors.night],
        ).createShader(rect),
    );

    final gold = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.gold.withValues(alpha: 0.85);

    // Inner frame with notched corners.
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(12), const Radius.circular(6)),
      gold,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(16), const Radius.circular(4)),
      gold..color = AppColors.gold.withValues(alpha: 0.35),
    );

    // Rays.
    final rays = Paint()
      ..strokeWidth = 0.8
      ..color = AppColors.gold.withValues(alpha: 0.28);
    for (var i = 0; i < 24; i++) {
      final angle = i * 3.14159265 * 2 / 24;
      final direction = Offset.fromDirection(angle);
      canvas.drawLine(
        center + direction * 62,
        center + direction * (i.isEven ? 96 : 82),
        rays,
      );
    }

    // Rings.
    canvas
      ..drawCircle(
        center,
        58,
        gold
          ..color = AppColors.gold
          ..strokeWidth = 1.4,
      )
      ..drawCircle(
        center,
        52,
        gold
          ..color = AppColors.gold.withValues(alpha: 0.5)
          ..strokeWidth = 0.8,
      );

    // Crescent moon.
    final moon = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: center, radius: 34)),
      Path()..addOval(
        Rect.fromCircle(center: center + const Offset(14, -8), radius: 30),
      ),
    );
    canvas.drawPath(
      moon,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.goldGlow, AppColors.goldDark],
        ).createShader(Rect.fromCircle(center: center, radius: 34)),
    );

    // Stars around.
    final starPaint = Paint()..color = AppColors.goldGlow;
    for (final (offset, radius) in const [
      (Offset(26, -30), 2.2),
      (Offset(36, 4), 1.4),
      (Offset(20, 26), 1.8),
      (Offset(-70, -120), 1.2),
      (Offset(74, -132), 1.6),
      (Offset(-78, 128), 1.6),
      (Offset(66, 120), 1.2),
    ]) {
      canvas.drawCircle(center + offset, radius, starPaint);
    }

    // Title.
    final title = TextPainter(
      text: const TextSpan(
        text: 'LE VILLAGE MAUDIT',
        style: TextStyle(
          fontFamily: AppFonts.display,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 2.6,
          color: AppColors.parchment,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    title.paint(canvas, Offset(center.dx - title.width / 2, size.height - 52));
  }

  @override
  bool shouldRepaint(_CardBackPainter oldDelegate) => false;
}
