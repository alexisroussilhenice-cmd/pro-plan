import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/services/narrator_voice.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/day_sky.dart';
import '../../../core/widgets/gold_button.dart';
import '../../../core/widgets/night_sky.dart';
import '../../roles/domain/role.dart';
import '../../roles/presentation/role_card.dart';
import '../domain/game.dart';
import '../domain/setup.dart';
import 'village_circle.dart';

/// The whole game on one phone: nights, days, votes and the end.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.game,
    required this.narrator,
    required this.onReplay,
    required this.onHome,
  });

  final Game game;
  final Narrator narrator;
  final VoidCallback onReplay;
  final VoidCallback onHome;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final NarratorVoice _voice = NarratorVoice(
    enabled: widget.narrator == Narrator.app,
  );
  Phase? _spoken;

  Game get game => widget.game;
  bool get _human => widget.narrator == Narrator.human;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
    game.addListener(_onPhase);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onPhase());
  }

  @override
  void dispose() {
    game.removeListener(_onPhase);
    _voice.stop();
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  void _onPhase() {
    final phase = game.phase;
    if (identical(phase, _spoken)) return;
    _spoken = phase;
    final line = lineFor(phase, game);
    if (line == null) return;
    final spoken = _voice.say(line);
    if (phase is Interlude && !_human) {
      spoken.then((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 1800));
        if (mounted && identical(game.phase, phase)) game.endInterlude();
      });
    }
  }

  Future<bool> _confirmQuit() async {
    final quit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.night,
        title: const Text('Quitter la partie ?', style: AppText.title),
        content: const Text(
          'La partie en cours sera perdue.',
          style: AppText.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continuer'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Quitter'),
          ),
        ],
      ),
    );
    return quit ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        final phase = game.phase;
        final day = switch (phase) {
          Announcement() ||
          HunterTurn() ||
          Debate() ||
          VoteTurn() ||
          GameOver() => true,
          _ => false,
        };
        final view = SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            switchInCurve: Curves.easeOutCubic,
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: ScaleTransition(
                scale: Tween(begin: 0.97, end: 1.0).animate(a),
                child: child,
              ),
            ),
            child: KeyedSubtree(key: ValueKey(phase), child: _viewFor(phase)),
          ),
        );
        return PopScope(
          canPop: phase is GameOver,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            if (await _confirmQuit()) widget.onHome();
          },
          child: Scaffold(
            body: AnimatedSwitcher(
              duration: const Duration(milliseconds: 1200),
              child: day
                  ? DaySky(key: const ValueKey('day'), child: view)
                  : NightSky(key: const ValueKey('night'), child: view),
            ),
          ),
        );
      },
    );
  }

  Widget _viewFor(Phase phase) => switch (phase) {
    Nightfall(:final night) => _NightfallView(
      night: night,
      human: _human,
      onStart: game.beginNight,
    ),
    Interlude(:final line) => _InterludeView(
      line: line,
      human: _human,
      onNext: game.endInterlude,
    ),
    CupidTurn() => _PickView(
      key: const ValueKey('cupid'),
      game: game,
      eyebrow: 'CUPIDON',
      title: 'Choisis les deux amoureux',
      count: 2,
      canPick: (_) => true,
      confirm: (s) => 'Unir ${s[0].name} et ${s[1].name}',
      onDone: (s) => game.chooseLovers(s[0], s[1]),
    ),
    LoversTurn(:final a, :final b) => _LoversView(
      a: a,
      b: b,
      onDone: game.loversSeen,
    ),
    SeerTurn(:final seer) => _PickView(
      key: const ValueKey('seer'),
      game: game,
      eyebrow: 'VOYANTE',
      title: 'Qui veux-tu espionner ?',
      canPick: (p) => p != seer,
      confirm: (s) => 'Voir le rôle de ${s[0].name}',
      onDone: (s) => game.seerLooksAt(s[0]),
    ),
    SeerVision(:final target) => _SeerVisionView(
      target: target,
      onDone: game.seerDone,
    ),
    WolvesTurn() => _PickView(
      key: const ValueKey('wolves'),
      game: game,
      eyebrow: 'LOUPS-GAROUS',
      title: 'Qui dévorez-vous cette nuit ?',
      lowFire: true,
      canPick: (p) => !p.isWolf,
      marks: {for (final p in game.alive.where((p) => p.isWolf)) p: Icons.pets},
      confirm: (s) => 'Dévorer ${s[0].name}',
      onDone: (s) => game.wolvesChoose(s[0]),
    ),
    final WitchTurn turn => _WitchView(game: game, turn: turn),
    Announcement() => _AnnouncementView(
      announcement: phase,
      game: game,
      onDone: game.announcementDone,
    ),
    HunterTurn(:final hunter) => _PickView(
      key: const ValueKey('hunter'),
      game: game,
      eyebrow: 'LE CHASSEUR',
      title: '${hunter.name}, qui emportes-tu avec toi ?',
      canPick: (p) => p != hunter,
      confirm: (s) => 'Tirer sur ${s[0].name}',
      onDone: (s) => game.hunterShoots(s[0]),
    ),
    Debate(:final day) => _DebateView(
      day: day,
      game: game,
      onVote: game.startVote,
    ),
    VoteTurn() => _PickView(
      key: const ValueKey('vote'),
      game: game,
      eyebrow: 'LE VOTE',
      title: 'Qui le village élimine-t-il ?',
      canPick: (_) => true,
      confirm: (s) => 'Éliminer ${s[0].name}',
      onDone: (s) => game.villageVotes(s[0]),
      secondary: ('Égalité : personne', () => game.villageVotes(null)),
    ),
    GameOver(:final winner) => _GameOverView(
      game: game,
      winner: winner,
      onReplay: widget.onReplay,
      onHome: widget.onHome,
    ),
  };
}

// ------------------------------------------------------------------ lines

/// What the game master says when [phase] begins.
String? lineFor(Phase phase, Game game) => switch (phase) {
  Nightfall(night: 1) => 'Posez le téléphone au milieu du cercle. La première nuit va tomber sur le village.',
  Nightfall() => 'La nuit revient sur le village.',
  Interlude(:final line) => line,
  Announcement(kind: AnnouncementKind.dawn, :final deaths) =>
    'Le soleil se lève. Tout le monde ouvre les yeux. ${deaths.isEmpty ? "Miracle, personne n'est mort cette nuit." : _deathLines(deaths)}',
  Announcement(kind: AnnouncementKind.vote, :final deaths) =>
    deaths.isEmpty ? "Le village n'a éliminé personne." : _deathLines(deaths),
  Announcement(kind: AnnouncementKind.hunter, :final deaths) => _deathLines(
    deaths,
  ),
  HunterTurn(:final hunter) =>
    '${hunter.name} était le Chasseur. Dans un dernier souffle, il tire sur quelqu\'un.',
  Debate() => 'Le village débat. Qui sont les loups ?',
  VoteTurn() => 'Le débat est fini. Le village doit voter.',
  GameOver(:final winner) => _winnerTitle(winner),
  _ => null,
};

String _deathLines(List<Death> deaths) => deaths
    .map(
      (d) =>
          '${_deathText(d)} ${d.player.name} était ${_article(d.player.role)}.',
    )
    .join(' ');

String _deathText(Death d) => switch (d.cause) {
  DeathCause.wolves => '${d.player.name} a été dévoré par les loups.',
  DeathCause.poison => '${d.player.name} a été empoisonné.',
  DeathCause.vote => 'Le village a éliminé ${d.player.name}.',
  DeathCause.hunter => 'Le Chasseur a abattu ${d.player.name}.',
  DeathCause.heartbreak => '${d.player.name} meurt de chagrin.',
};

String _article(Role role) => switch (role.id) {
  RoleId.werewolf => 'un Loup-Garou',
  RoleId.villager => 'un Simple Villageois',
  RoleId.seer => 'la Voyante',
  RoleId.witch => 'la Sorcière',
  RoleId.hunter => 'le Chasseur',
  RoleId.cupid => 'Cupidon',
  _ => role.name,
};

String _winnerTitle(Winner w) => switch (w) {
  Winner.village => 'Le village a gagné !',
  Winner.wolves => 'Les loups-garous ont gagné !',
  Winner.lovers => 'Les amoureux ont gagné !',
  Winner.nobody => 'Personne n\'a survécu.',
};

// ------------------------------------------------------------------ views

/// Common layout: header, a body that fills the space, buttons at the bottom.
class _Frame extends StatelessWidget {
  const _Frame({
    required this.eyebrow,
    required this.title,
    this.subtitle,
    required this.body,
    this.actions = const [],
  });

  final String eyebrow;
  final String title;
  final String? subtitle;
  final Widget body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
      child: Column(
        children: [
          Text(eyebrow, style: AppText.eyebrow, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppText.title.copyWith(fontSize: 25),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(subtitle!, textAlign: TextAlign.center, style: AppText.body),
          ],
          const SizedBox(height: 14),
          Expanded(child: body),
          for (final a in actions) ...[const SizedBox(height: 12), a],
        ],
      ),
    );
  }
}

class _NightfallView extends StatelessWidget {
  const _NightfallView({
    required this.night,
    required this.human,
    required this.onStart,
  });

  final int night;
  final bool human;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return _Frame(
      eyebrow: 'NUIT $night',
      title: night == 1 ? 'La première nuit' : 'La nuit tombe',
      subtitle: human
          ? 'Meneur : lis les phrases affichées à voix haute.'
          : 'Posez le téléphone au milieu, son allumé. Le meneur, c\'est lui.',
      body: const Center(
        child: Icon(Icons.nightlight_round, size: 88, color: AppColors.gold),
      ),
      actions: [GoldButton(label: 'Le village s\'endort', onPressed: onStart)],
    );
  }
}

class _InterludeView extends StatelessWidget {
  const _InterludeView({
    required this.line,
    required this.human,
    required this.onNext,
  });

  final String line;
  final bool human;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
      child: Column(
        children: [
          Text(human ? 'À LIRE À VOIX HAUTE' : 'CHUT…', style: AppText.eyebrow),
          const Spacer(),
          const Icon(Icons.bedtime_outlined, size: 52, color: AppColors.gold),
          const SizedBox(height: 28),
          Text(
            line,
            textAlign: TextAlign.center,
            style: AppText.title.copyWith(
              fontSize: human ? 24 : 19,
              height: 1.35,
              color: human ? AppColors.parchment : AppColors.inkSoft,
            ),
          ),
          const Spacer(),
          if (human)
            GoldButton(label: 'Suivant', onPressed: onNext)
          else
            TextButton(
              onPressed: onNext,
              child: Text(
                'Passer',
                style: AppText.body.copyWith(color: AppColors.inkMuted),
              ),
            ),
        ],
      ),
    );
  }
}

/// Choose one or two players in the circle, then confirm.
class _PickView extends StatefulWidget {
  const _PickView({
    super.key,
    required this.game,
    required this.eyebrow,
    required this.title,
    required this.canPick,
    required this.confirm,
    required this.onDone,
    this.count = 1,
    this.lowFire = false,
    this.marks = const {},
    this.secondary,
  });

  final Game game;
  final String eyebrow;
  final String title;
  final bool Function(Player) canPick;
  final String Function(List<Player>) confirm;
  final ValueChanged<List<Player>> onDone;
  final int count;
  final bool lowFire;
  final Map<Player, IconData> marks;
  final (String, VoidCallback)? secondary;

  @override
  State<_PickView> createState() => _PickViewState();
}

class _PickViewState extends State<_PickView> {
  final List<Player> _picked = [];

  void _tap(Player p) {
    setState(() {
      if (_picked.remove(p)) return;
      if (_picked.length == widget.count) _picked.removeAt(0);
      _picked.add(p);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ready = _picked.length == widget.count;
    final left = widget.count - _picked.length;
    return _Frame(
      eyebrow: widget.eyebrow,
      title: widget.title,
      subtitle: ready
          ? null
          : widget.count == 1
          ? 'Touche un joueur.'
          : 'Touche encore $left joueur${left > 1 ? 's' : ''}.',
      body: VillageCircle(
        players: widget.game.players,
        canPick: widget.canPick,
        selected: _picked.toSet(),
        onPick: _tap,
        lowFire: widget.lowFire,
        marks: widget.marks,
      ),
      actions: [
        GoldButton(
          label: ready ? widget.confirm(_picked) : 'Choisis',
          onPressed: ready ? () => widget.onDone(List.of(_picked)) : null,
        ),
        if (widget.secondary case (final label, final action))
          TextButton(
            onPressed: action,
            child: Text(
              label,
              style: AppText.body.copyWith(color: AppColors.goldLight),
            ),
          ),
      ],
    );
  }
}

class _LoversView extends StatelessWidget {
  const _LoversView({required this.a, required this.b, required this.onDone});

  final Player a, b;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return _Frame(
      eyebrow: 'LES AMOUREUX',
      title: 'Vous êtes liés pour la vie',
      subtitle: 'Si l\'un de vous meurt, l\'autre meurt de chagrin. Regardez-vous, puis fermez les yeux.',
      body: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(child: _NameTile(a.name)),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: Icon(Icons.favorite, color: Color(0xFFE46A6F), size: 40),
            ),
            Flexible(child: _NameTile(b.name)),
          ],
        ),
      ),
      actions: [GoldButton(label: 'On s\'est vus', onPressed: onDone)],
    );
  }
}

class _NameTile extends StatelessWidget {
  const _NameTile(this.name);
  final String name;

  @override
  Widget build(BuildContext context) => Text(
    name,
    textAlign: TextAlign.center,
    style: AppText.title.copyWith(fontSize: 28),
  );
}

class _SeerVisionView extends StatelessWidget {
  const _SeerVisionView({required this.target, required this.onDone});

  final Player target;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return _Frame(
      eyebrow: 'VOYANTE',
      title: 'Le rôle de ${target.name}',
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: RoleCard(role: target.role, foilIntensity: 0.6),
        ),
      ),
      actions: [GoldButton(label: 'J\'ai vu', onPressed: onDone)],
    );
  }
}

class _WitchView extends StatefulWidget {
  const _WitchView({required this.game, required this.turn});

  final Game game;
  final WitchTurn turn;

  @override
  State<_WitchView> createState() => _WitchViewState();
}

class _WitchViewState extends State<_WitchView> {
  late bool _askHeal = widget.turn.canHeal;
  bool _heal = false;
  Player? _poison;

  void _finish() => widget.game.witchDone(heal: _heal, poison: _poison);

  @override
  Widget build(BuildContext context) {
    final turn = widget.turn;
    final victim = turn.victim;
    if (_askHeal) {
      return _Frame(
        eyebrow: 'SORCIÈRE',
        title:
            '${victim!.name} a été dévoré${victim == turn.witch ? ' : c\'est toi !' : ''}',
        subtitle: 'Veux-tu utiliser ta potion de vie pour le sauver ?',
        body: const Center(
          child: Icon(Icons.local_drink, size: 80, color: Color(0xFF8FD6A0)),
        ),
        actions: [
          GoldButton(
            label: 'Sauver ${victim.name}',
            onPressed: () => setState(() {
              _heal = true;
              _askHeal = false;
              if (!turn.canPoison) _finish();
            }),
          ),
          TextButton(
            onPressed: () => setState(() {
              _askHeal = false;
              if (!turn.canPoison) _finish();
            }),
            child: Text(
              'Ne pas le sauver',
              style: AppText.body.copyWith(color: AppColors.goldLight),
            ),
          ),
        ],
      );
    }
    final intro = victim == null
        ? 'Les loups n\'ont tué personne.'
        : _heal
        ? '${victim.name} est sauvé.'
        : turn.canHeal
        ? '${victim.name} mourra à l\'aube.'
        : '${victim.name} a été dévoré. Ta potion de vie est déjà utilisée.';
    return _Frame(
      eyebrow: 'SORCIÈRE',
      title: 'Ta potion de mort',
      subtitle: '$intro Veux-tu empoisonner quelqu\'un ?',
      body: VillageCircle(
        players: widget.game.players,
        canPick: (p) => p != turn.witch,
        selected: {?_poison},
        onPick: (p) => setState(() => _poison = _poison == p ? null : p),
      ),
      actions: [
        GoldButton(
          label: _poison == null ? 'Choisis' : 'Empoisonner ${_poison!.name}',
          onPressed: _poison == null ? null : _finish,
        ),
        TextButton(
          onPressed: () {
            _poison = null;
            _finish();
          },
          child: Text(
            'Ne pas empoisonner',
            style: AppText.body.copyWith(color: AppColors.goldLight),
          ),
        ),
      ],
    );
  }
}

class _AnnouncementView extends StatelessWidget {
  const _AnnouncementView({
    required this.announcement,
    required this.game,
    required this.onDone,
  });

  final Announcement announcement;
  final Game game;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final deaths = announcement.deaths;
    final (eyebrow, title) = switch (announcement.kind) {
      AnnouncementKind.dawn => ('LE JOUR SE LÈVE', 'Le village se réveille'),
      AnnouncementKind.vote => ('LE VERDICT', 'Le village a tranché'),
      AnnouncementKind.hunter => ('LE CHASSEUR', 'Le dernier tir'),
    };
    return _Frame(
      eyebrow: eyebrow,
      title: title,
      body: deaths.isEmpty
          ? Center(
              child: Text(
                announcement.kind == AnnouncementKind.dawn
                    ? 'Personne n\'est mort cette nuit.'
                    : 'Personne n\'est éliminé.',
                textAlign: TextAlign.center,
                style: AppText.title.copyWith(fontSize: 22),
              ),
            )
          : ListView(children: [for (final d in deaths) _DeathTile(death: d)]),
      actions: [GoldButton(label: 'Continuer', onPressed: onDone)],
    );
  }
}

class _DeathTile extends StatelessWidget {
  const _DeathTile({required this.death});

  final Death death;

  @override
  Widget build(BuildContext context) {
    final p = death.player;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: RoleCard(role: p.role, illustrationCacheWidth: 240),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: AppText.title.copyWith(fontSize: 24)),
                const SizedBox(height: 6),
                Text(
                  _deathText(death),
                  style: AppText.body.copyWith(color: AppColors.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  'C\'était ${_article(p.role)}.',
                  style: AppText.body.copyWith(
                    color: p.role.camp.labelColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DebateView extends StatefulWidget {
  const _DebateView({
    required this.day,
    required this.game,
    required this.onVote,
  });

  final int day;
  final Game game;
  final VoidCallback onVote;

  @override
  State<_DebateView> createState() => _DebateViewState();
}

class _DebateViewState extends State<_DebateView> {
  static const _minute = 60;
  int _left = 3 * _minute;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_left > 0) setState(() => _left--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mm = _left ~/ 60, ss = (_left % 60).toString().padLeft(2, '0');
    final living = widget.game.alive.length;
    return _Frame(
      eyebrow: 'JOUR ${widget.day}',
      title: 'Le village débat',
      subtitle: '$living survivants. Trouvez les loups !',
      body: Column(
        children: [
          GestureDetector(
            onTap: () => setState(() => _left += _minute),
            child: Text(
              '$mm:$ss',
              style: AppText.title.copyWith(
                fontSize: 44,
                color: _left == 0
                    ? const Color(0xFFE46A6F)
                    : AppColors.parchment,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Text(
            'Touche le minuteur pour ajouter une minute.',
            style: AppText.body.copyWith(fontSize: 12),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: VillageCircle(players: widget.game.players, lowFire: true),
          ),
        ],
      ),
      actions: [GoldButton(label: 'Passer au vote', onPressed: widget.onVote)],
    );
  }
}

class _GameOverView extends StatelessWidget {
  const _GameOverView({
    required this.game,
    required this.winner,
    required this.onReplay,
    required this.onHome,
  });

  final Game game;
  final Winner winner;
  final VoidCallback onReplay;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return _Frame(
      eyebrow: 'FIN DE LA PARTIE',
      title: _winnerTitle(winner),
      body: ListView(
        children: [
          for (final p in game.players)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Icon(
                    game.won(p, winner)
                        ? Icons.emoji_events
                        : Icons.circle_outlined,
                    size: 18,
                    color: game.won(p, winner)
                        ? AppColors.goldGlow
                        : AppColors.inkMuted.withValues(alpha: 0.4),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      p.name,
                      style: AppText.body.copyWith(
                        fontSize: 17,
                        color: AppColors.parchment,
                        decoration: p.alive ? null : TextDecoration.lineThrough,
                      ),
                    ),
                  ),
                  if (game.isLover(p))
                    const Padding(
                      padding: EdgeInsets.only(right: 6),
                      child: Icon(
                        Icons.favorite,
                        size: 14,
                        color: Color(0xFFE46A6F),
                      ),
                    ),
                  Text(
                    p.role.name,
                    style: AppText.body.copyWith(
                      color: p.role.camp.labelColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      actions: [
        GoldButton(label: 'Rejouer', onPressed: onReplay),
        TextButton(
          onPressed: onHome,
          child: Text(
            'Accueil',
            style: AppText.body.copyWith(color: AppColors.goldLight),
          ),
        ),
      ],
    );
  }
}
