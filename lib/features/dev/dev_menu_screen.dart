import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/gold_button.dart';
import '../../core/widgets/night_sky.dart';
import '../reveal/domain/reveal_flow.dart';
import '../reveal/presentation/role_reveal_screen.dart';
import '../roles/data/role_catalog.dart';
import '../roles/presentation/card_gallery_screen.dart';

/// Temporary entry point to try the screens built so far.
/// Will be replaced by the real menu (screen 1).
class DevMenuScreen extends StatelessWidget {
  const DevMenuScreen({super.key});

  static const _demoNames = ['Alexis', 'Léa', 'Hugo', 'Inès', 'Malo', 'Zoé'];

  List<SeatedPlayer> _dealDemo(int count) {
    final deck = [...RoleCatalog.v1]..shuffle(math.Random());
    return [
      for (var i = 0; i < count; i++)
        SeatedPlayer(name: _demoNames[i], role: deck[i % deck.length]),
    ];
  }

  void _startReveal(BuildContext context, DeviceMode mode) {
    final players = _dealDemo(mode == DeviceMode.sharedPhone ? 4 : 1);
    final flow = RevealFlow(mode: mode, players: players);
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (context) => RoleRevealScreen(
              flow: flow,
              onFinished: () => Navigator.of(context).pop(),
            ),
          ),
        )
        .whenComplete(flow.dispose);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NightSky(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const Spacer(),
                const Text('APERÇU DES ÉCRANS', style: AppText.eyebrow),
                const SizedBox(height: 10),
                const Text(
                  'Le Village Maudit',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppFonts.display,
                    fontWeight: FontWeight.w700,
                    fontSize: 36,
                    letterSpacing: 2,
                    color: AppColors.parchment,
                  ),
                ),
                const Spacer(),
                GoldButton(
                  label: 'Rôle · téléphone partagé',
                  onPressed: () =>
                      _startReveal(context, DeviceMode.sharedPhone),
                ),
                const SizedBox(height: 16),
                GoldButton(
                  label: 'Rôle · mon téléphone',
                  onPressed: () =>
                      _startReveal(context, DeviceMode.onePhonePerPlayer),
                ),
                const SizedBox(height: 16),
                GoldButton(
                  label: 'Les 33 cartes',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CardGalleryScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
