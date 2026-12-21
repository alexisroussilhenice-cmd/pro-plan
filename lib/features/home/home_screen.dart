import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/campfire.dart';
import '../../core/widgets/gold_button.dart';
import '../../core/widgets/night_sky.dart';
import '../game/domain/game.dart';
import '../game/presentation/game_screen.dart';
import '../reveal/domain/reveal_flow.dart';
import '../reveal/presentation/role_reveal_screen.dart';
import '../roles/presentation/card_gallery_screen.dart';
import '../setup/setup_screen.dart';

/// First screen: start a game around one phone, or browse the cards.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NightSky(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
            child: Column(
              children: [
                const Spacer(),
                const Text('ENTRE AMIS, AUTOUR DU FEU', style: AppText.eyebrow),
                const SizedBox(height: 12),
                const Text(
                  'Loup Garou',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppFonts.display,
                    fontWeight: FontWeight.w700,
                    fontSize: 44,
                    letterSpacing: 2,
                    color: AppColors.parchment,
                  ),
                ),
                const Expanded(
                  flex: 3,
                  child: Center(
                    child: SizedBox(height: 260, child: Campfire()),
                  ),
                ),
                GoldButton(
                  label: 'Nouvelle partie',
                  onPressed: () => GameFlow.start(context),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CardGalleryScreen(),
                    ),
                  ),
                  child: Text(
                    'Les 33 cartes',
                    style: AppText.body.copyWith(color: AppColors.goldLight),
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

/// Chains the screens of a game: setup, secret reveal, then the game.
abstract final class GameFlow {
  static void start(BuildContext context, [GameSettings? initial]) {
    Navigator.of(context).push(_setup(initial));
  }

  static Route<void> _setup(GameSettings? initial) => MaterialPageRoute(
    builder: (context) => SetupScreen(
      initial: initial,
      onDeal: (settings) =>
          Navigator.of(context).pushReplacement(_reveal(settings)),
    ),
  );

  static Route<void> _reveal(GameSettings settings) {
    final n = settings.names.length;
    final cards = settings.composition.deal(n);
    final game = Game(
      seats: [
        for (var i = 0; i < n; i++) (name: settings.names[i], role: cards[i]),
      ],
    );
    final flow = RevealFlow(
      mode: DeviceMode.sharedPhone,
      players: [
        for (final p in game.players) SeatedPlayer(name: p.name, role: p.role),
      ],
    );
    return MaterialPageRoute(
      builder: (context) => RoleRevealScreen(
        flow: flow,
        onFinished: () {
          Navigator.of(context).pushReplacement(_game(game, settings));
          flow.dispose();
        },
      ),
    );
  }

  static Route<void> _game(Game game, GameSettings settings) =>
      MaterialPageRoute(
        builder: (context) => GameScreen(
          game: game,
          narrator: settings.narrator,
          onReplay: () =>
              Navigator.of(context).pushReplacement(_setup(settings)),
          onHome: () =>
              Navigator.of(context).popUntil((route) => route.isFirst),
        ),
      );
}
