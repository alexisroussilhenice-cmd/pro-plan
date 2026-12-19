import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../core/widgets/night_sky.dart';
import '../domain/reveal_flow.dart';
import 'hold_to_reveal_card.dart';

/// Screen 4: each player discovers their role in secret.
class RoleRevealScreen extends StatefulWidget {
  const RoleRevealScreen({
    super.key,
    required this.flow,
    required this.onFinished,
  });

  final RevealFlow flow;

  /// Everybody has seen their role: the first night can start.
  final VoidCallback onFinished;

  @override
  State<RoleRevealScreen> createState() => _RoleRevealScreenState();
}

class _RoleRevealScreenState extends State<RoleRevealScreen> {
  bool _cardShown = false;
  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decode every dealt illustration up front: a card must never turn
    // over onto an empty frame.
    if (_precached) return;
    _precached = true;
    for (final player in widget.flow.players) {
      precacheImage(AssetImage(player.role.illustration), context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: widget.flow,
        builder: (context, _) {
          final step = widget.flow.step;
          return NightSky(
            mistDensity: _cardShown ? 1 : 0,
            child: SafeArea(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 550),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: _stepTransition,
                child: switch (step) {
                  HandOver(:final player) => _HandOverView(
                    key: ValueKey('handover-${widget.flow.index}'),
                    playerName: player.name,
                    position: widget.flow.index + 1,
                    total: widget.flow.players.length,
                    onConfirm: widget.flow.confirmHandOver,
                  ),
                  Discover(:final player) => _DiscoverView(
                    key: ValueKey('discover-${widget.flow.index}'),
                    player: player,
                    isLast: widget.flow.index == widget.flow.players.length - 1,
                    sharedPhone: widget.flow.mode == DeviceMode.sharedPhone,
                    onRevealChanged: (shown) =>
                        setState(() => _cardShown = shown),
                    onSeen: widget.flow.markSeen,
                  ),
                  AllRevealed() => _AllRevealedView(
                    key: const ValueKey('done'),
                    onStart: widget.onFinished,
                  ),
                },
              ),
            ),
          );
        },
      ),
    );
  }

  static Widget _stepTransition(Widget child, Animation<double> animation) {
    return FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.94, end: 1).animate(animation),
        child: child,
      ),
    );
  }
}

class _HandOverView extends StatelessWidget {
  const _HandOverView({
    super.key,
    required this.playerName,
    required this.position,
    required this.total,
    required this.onConfirm,
  });

  final String playerName;
  final int position;
  final int total;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 32),
      child: Column(
        children: [
          Text('JOUEUR $position SUR $total', style: AppText.eyebrow),
          const Spacer(),
          const Icon(
            Icons.phonelink_lock_outlined,
            size: 44,
            color: AppColors.gold,
          ),
          const SizedBox(height: 28),
          Text(
            'Passe le téléphone à',
            style: AppText.body.copyWith(fontSize: 17),
          ),
          const SizedBox(height: 10),
          Text(
            playerName,
            textAlign: TextAlign.center,
            style: AppText.title.copyWith(fontSize: 40),
          ),
          const SizedBox(height: 20),
          const Text(
            "Personne d'autre ne doit regarder l'écran.",
            textAlign: TextAlign.center,
            style: AppText.body,
          ),
          const Spacer(),
          GoldButton(label: "C'est moi, $playerName", onPressed: onConfirm),
        ],
      ),
    );
  }
}

class _DiscoverView extends StatefulWidget {
  const _DiscoverView({
    super.key,
    required this.player,
    required this.isLast,
    required this.sharedPhone,
    required this.onRevealChanged,
    required this.onSeen,
  });

  final SeatedPlayer player;
  final bool isLast;
  final bool sharedPhone;
  final ValueChanged<bool> onRevealChanged;
  final VoidCallback onSeen;

  @override
  State<_DiscoverView> createState() => _DiscoverViewState();
}

class _DiscoverViewState extends State<_DiscoverView> {
  bool _seenOnce = false;
  bool _shown = false;

  String get _doneLabel {
    if (!widget.sharedPhone) return "J'ai mémorisé";
    return widget.isLast ? 'Terminer' : 'Joueur suivant';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      child: Column(
        children: [
          Text(widget.player.name.toUpperCase(), style: AppText.eyebrow),
          const SizedBox(height: 8),
          const Text('Ton rôle secret', style: AppText.title),
          const SizedBox(height: 24),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: HoldToRevealCard(
                  role: widget.player.role,
                  onFirstReveal: () => setState(() => _seenOnce = true),
                  onRevealChanged: (shown) {
                    setState(() => _shown = shown);
                    widget.onRevealChanged(shown);
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          AnimatedOpacity(
            opacity: _shown ? 0 : 1,
            duration: const Duration(milliseconds: 250),
            child: Text(
              _seenOnce
                  ? 'Tu peux revoir ta carte autant que tu veux.'
                  : 'Garde ton doigt sur la carte pour la retourner.',
              textAlign: TextAlign.center,
              style: AppText.body,
            ),
          ),
          const SizedBox(height: 20),
          AnimatedSlide(
            offset: _seenOnce ? Offset.zero : const Offset(0, 0.4),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: _seenOnce ? 1 : 0,
              duration: const Duration(milliseconds: 350),
              child: GoldButton(
                label: _doneLabel,
                onPressed: _seenOnce && !_shown ? widget.onSeen : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AllRevealedView extends StatelessWidget {
  const _AllRevealedView({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 32),
      child: Column(
        children: [
          const Spacer(),
          const Icon(Icons.nightlight_round, size: 48, color: AppColors.gold),
          const SizedBox(height: 24),
          const Text(
            'Tout le monde connaît son rôle',
            textAlign: TextAlign.center,
            style: AppText.title,
          ),
          const SizedBox(height: 16),
          Text(
            'Posez les téléphones.\nLa nuit tombe sur le village…',
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(fontSize: 17),
          ),
          const Spacer(),
          GoldButton(label: 'Que la nuit commence', onPressed: onStart),
        ],
      ),
    );
  }
}
