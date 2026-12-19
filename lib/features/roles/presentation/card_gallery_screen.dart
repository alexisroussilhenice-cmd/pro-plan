import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/night_sky.dart';
import '../data/role_catalog.dart';
import '../domain/role.dart';
import 'role_card.dart';

/// Every card of the deck; tap one to see it up close.
class CardGalleryScreen extends StatelessWidget {
  const CardGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.parchment,
        title: const Text(
          'Les 33 cartes',
          style: TextStyle(
            fontFamily: AppFonts.display,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
          ),
        ),
      ),
      body: NightSky(
        child: SafeArea(
          bottom: false,
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 180,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: kCardDesignSize.aspectRatio,
            ),
            itemCount: RoleCatalog.all.length,
            itemBuilder: (context, index) {
              final role = RoleCatalog.all[index];
              return GestureDetector(
                onTap: () => _open(context, role),
                child: Hero(
                  tag: role.id,
                  child: RoleCard(
                    role: role,
                    illustrationCacheWidth: (180 * dpr).round(),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, Role role) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: const Color(0xD9060B16),
        barrierDismissible: true,
        transitionDuration: const Duration(milliseconds: 450),
        reverseTransitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (context, animation, _) => _CardCloseUp(role: role),
        transitionsBuilder: (context, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }
}

class _CardCloseUp extends StatefulWidget {
  const _CardCloseUp({required this.role});

  final Role role;

  @override
  State<_CardCloseUp> createState() => _CardCloseUpState();
}

class _CardCloseUpState extends State<_CardCloseUp> {
  Offset _tilt = Offset.zero;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      onPanUpdate: (details) {
        final size = context.size ?? Size.zero;
        setState(() {
          _tilt = Offset(
            (details.localPosition.dx / size.width * 2 - 1).clamp(-1, 1),
            (details.localPosition.dy / size.height * 2 - 1).clamp(-1, 1),
          );
        });
      },
      onPanEnd: (_) => setState(() => _tilt = Offset.zero),
      child: ColoredBox(
        color: Colors.transparent,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: TweenAnimationBuilder<Offset>(
                tween: Tween(end: _tilt),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                builder: (context, tilt, child) => Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0011)
                    ..rotateX(-tilt.dy * 0.2)
                    ..rotateY(tilt.dx * 0.25),
                  child: Hero(
                    tag: widget.role.id,
                    child: RoleCard(
                      role: widget.role,
                      tilt: tilt,
                      foilIntensity: 0.8,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
