import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/campfire.dart';
import '../domain/game.dart';

/// Colour of each seat around the fire.
const List<Color> seatColors = [
  Color(0xFFE9A27C),
  Color(0xFF7FB7A4),
  Color(0xFFD98B9F),
  Color(0xFF9AA8E0),
  Color(0xFFE5C56E),
  Color(0xFFB99BD8),
  Color(0xFF79B6D6),
  Color(0xFFC9B39A),
  Color(0xFFA7C77B),
  Color(0xFFE08A6E),
  Color(0xFF8FC9C3),
  Color(0xFFD7A1D0),
  Color(0xFFB7B0E8),
  Color(0xFFE3B38A),
  Color(0xFF8DB0C9),
  Color(0xFFCFC07A),
  Color(0xFFC49A8B),
  Color(0xFF9BC59D),
];

/// The village sitting in a circle around the campfire. Tapping a player
/// selects them when [canPick] allows it.
class VillageCircle extends StatelessWidget {
  const VillageCircle({
    super.key,
    required this.players,
    this.canPick,
    this.selected = const {},
    this.onPick,
    this.lowFire = false,
    this.marks = const {},
  });

  final List<Player> players;

  /// Which players can be tapped. `null`: nobody.
  final bool Function(Player)? canPick;
  final Set<Player> selected;
  final ValueChanged<Player>? onPick;
  final bool lowFire;

  /// A small symbol drawn next to some players (lovers, the seer…).
  final Map<Player, IconData> marks;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        final n = players.length;
        final ry0 = h / 2, rx0 = w / 2;
        final perimeter = 2 * math.pi * math.sqrt((rx0 * rx0 + ry0 * ry0) / 2);
        final d = (perimeter / n * 0.6).clamp(34.0, 60.0);
        final rx = rx0 - d / 2 - 6;
        final ry = math.min(ry0 - d / 2 - 18, rx * 1.2);
        final centre = Offset(w / 2, h / 2);
        final fireW = math.min(rx, ry) * 1.3;
        final fireH = fireW / Campfire.aspectRatio;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: centre.dx - rx * 0.55,
              top: centre.dy - ry * 0.32,
              width: rx * 1.1,
              height: ry * 0.64,
              child: const _Glow(),
            ),
            Positioned(
              left: centre.dx - fireW / 2,
              top: centre.dy - fireH * Campfire.hearth,
              width: fireW,
              height: fireH,
              child: IgnorePointer(child: Campfire(low: lowFire)),
            ),
            for (final p in players)
              _place(
                p,
                centre +
                    Offset(
                      math.cos(_angle(p.seat, n)) * rx,
                      math.sin(_angle(p.seat, n)) * ry,
                    ),
                d,
              ),
          ],
        );
      },
    );
  }

  static double _angle(int seat, int n) =>
      -math.pi / 2 + 2 * math.pi * seat / n;

  Widget _place(Player p, Offset at, double d) {
    final pickable = p.alive && (canPick?.call(p) ?? false);
    return Positioned(
      left: at.dx - d,
      top: at.dy - d / 2,
      width: d * 2,
      child: _Token(
        player: p,
        diameter: d,
        pickable: pickable,
        dimmed: canPick != null && !pickable,
        selected: selected.contains(p),
        mark: marks[p],
        onTap: pickable && onPick != null ? () => onPick!(p) : null,
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.rectangle,
        borderRadius: const BorderRadius.all(Radius.elliptical(400, 200)),
        gradient: RadialGradient(
          colors: [
            const Color(0xFFFF9A3C).withValues(alpha: 0.28),
            const Color(0x00FF9A3C),
          ],
        ),
      ),
    );
  }
}

class _Token extends StatelessWidget {
  const _Token({
    required this.player,
    required this.diameter,
    required this.pickable,
    required this.dimmed,
    required this.selected,
    required this.mark,
    required this.onTap,
  });

  final Player player;
  final double diameter;
  final bool pickable, dimmed, selected;
  final IconData? mark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = player;
    final colour = p.alive
        ? seatColors[p.seat % seatColors.length]
        : const Color(0xFF5B5E68);
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: p.alive ? p.name : '${p.name}, mort, ${p.role.name}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!();
              },
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 250),
          opacity: !p.alive ? 0.55 : (dimmed ? 0.45 : 1),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                scale: selected ? 1.14 : 1,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: diameter,
                      height: diameter,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          center: const Alignment(0, 0.5),
                          radius: 0.9,
                          colors: [
                            Color.lerp(colour, Colors.white, 0.25)!,
                            colour,
                            Color.lerp(colour, AppColors.night, 0.55)!,
                          ],
                          stops: const [0, 0.55, 1],
                        ),
                        border: Border.all(
                          color: selected
                              ? AppColors.goldGlow
                              : AppColors.gold.withValues(
                                  alpha: pickable ? 0.9 : 0.45,
                                ),
                          width: selected ? 3 : 1.2,
                        ),
                        boxShadow: [
                          if (selected)
                            BoxShadow(
                              color: AppColors.goldGlow.withValues(alpha: 0.7),
                              blurRadius: 18,
                            ),
                        ],
                      ),
                      child: p.alive
                          ? Text(
                              p.name.characters.first.toUpperCase(),
                              style: TextStyle(
                                fontFamily: AppFonts.display,
                                fontWeight: FontWeight.w700,
                                fontSize: diameter * 0.42,
                                color: AppColors.night,
                              ),
                            )
                          : Icon(
                              Icons.close_rounded,
                              size: diameter * 0.55,
                              color: AppColors.ink,
                            ),
                    ),
                    if (mark != null)
                      Positioned(
                        right: -4,
                        top: -4,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: AppColors.night,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            mark,
                            size: 13,
                            color: AppColors.goldGlow,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              Text(
                p.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(
                  fontSize: 12,
                  height: 1.1,
                  fontWeight: FontWeight.w600,
                  color: AppColors.parchment,
                  shadows: const [Shadow(blurRadius: 6, color: Colors.black)],
                ),
              ),
              if (!p.alive)
                Text(
                  p.role.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(
                    fontSize: 10,
                    height: 1.1,
                    color: p.role.camp.labelColor,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
