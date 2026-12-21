import 'package:flutter/foundation.dart';

import '../../roles/domain/camp.dart';
import '../../roles/domain/role.dart';

/// A player at the table during a game.
class Player {
  Player({required this.seat, required this.name, required this.role});

  /// Position around the fire, from 0. Also the player's identity.
  final int seat;
  final String name;
  final Role role;
  bool alive = true;

  bool get isWolf => role.camp == Camp.wolves;
  bool has(RoleId id) => role.id == id;

  @override
  String toString() => 'Player($name, ${role.name})';
}

enum DeathCause { wolves, poison, vote, hunter, heartbreak }

@immutable
class Death {
  const Death(this.player, this.cause);
  final Player player;
  final DeathCause cause;
}

enum Winner { village, wolves, lovers, nobody }

/// What the game is waiting for.
sealed class Phase {
  const Phase();
}

/// Everybody closes their eyes.
final class Nightfall extends Phase {
  const Nightfall(this.night);
  final int night;
}

/// A short pause between two night turns, read aloud.
final class Interlude extends Phase {
  const Interlude(this.line);
  final String line;
}

final class CupidTurn extends Phase {
  const CupidTurn();
}

final class LoversTurn extends Phase {
  const LoversTurn(this.a, this.b);
  final Player a;
  final Player b;
}

final class SeerTurn extends Phase {
  const SeerTurn(this.seer);
  final Player seer;
}

final class SeerVision extends Phase {
  const SeerVision(this.target);
  final Player target;
}

final class WolvesTurn extends Phase {
  const WolvesTurn();
}

final class WitchTurn extends Phase {
  const WitchTurn({
    required this.witch,
    required this.victim,
    required this.canHeal,
    required this.canPoison,
  });
  final Player witch;
  final Player? victim;
  final bool canHeal;
  final bool canPoison;
}

enum AnnouncementKind { dawn, vote, hunter }

/// Deaths are told to the whole village.
final class Announcement extends Phase {
  const Announcement(this.kind, this.deaths);
  final AnnouncementKind kind;
  final List<Death> deaths;
}

final class HunterTurn extends Phase {
  const HunterTurn(this.hunter);
  final Player hunter;
}

final class Debate extends Phase {
  const Debate(this.day);
  final int day;
}

final class VoteTurn extends Phase {
  const VoteTurn(this.day);
  final int day;
}

final class GameOver extends Phase {
  const GameOver(this.winner);
  final Winner winner;
}

enum _Step { cupid, lovers, seer, wolves, witch }

/// The rules of a game played around one phone.
///
/// Classic rules: deaths reveal the role, the witch may save herself,
/// lovers die together and the hunter shoots even when heartbroken.
class Game extends ChangeNotifier {
  Game({required List<({String name, Role role})> seats})
    : assert(seats.length >= 2),
      players = List.unmodifiable([
        for (var i = 0; i < seats.length; i++)
          Player(seat: i, name: seats[i].name, role: seats[i].role),
      ]);

  final List<Player> players;

  Phase _phase = const Nightfall(1);
  Phase get phase => _phase;

  int _night = 1;
  int get night => _night;

  Player? _loverA, _loverB;
  Player? get loverA => _loverA;
  Player? get loverB => _loverB;
  bool isLover(Player p) => p == _loverA || p == _loverB;

  bool _healLeft = true, _poisonLeft = true;
  bool get healLeft => _healLeft;
  bool get poisonLeft => _poisonLeft;

  bool _hunterShot = false;
  Player? _victim;
  bool _resumeToDay = true;
  _Step? _pending;

  Iterable<Player> get alive => players.where((p) => p.alive);

  Player? _aliveWith(RoleId id) {
    for (final p in players) {
      if (p.alive && p.has(id)) return p;
    }
    return null;
  }

  // ---------------------------------------------------------------- night

  /// The village is asleep: call the first role.
  void beginNight() {
    if (_phase is! Nightfall) return;
    _victim = null;
    _next(after: null);
  }

  /// The pause has been read: wake the next role.
  void endInterlude() {
    if (_phase is! Interlude) return;
    final step = _pending;
    _pending = null;
    _go(_turnFor(step!));
  }

  void chooseLovers(Player a, Player b) {
    if (_phase is! CupidTurn || a == b) return;
    _loverA = a;
    _loverB = b;
    _next(after: _Step.cupid);
  }

  void loversSeen() {
    if (_phase is! LoversTurn) return;
    _next(after: _Step.lovers);
  }

  void seerLooksAt(Player target) {
    if (_phase is! SeerTurn || !target.alive) return;
    _go(SeerVision(target));
  }

  void seerDone() {
    if (_phase is! SeerVision) return;
    _next(after: _Step.seer);
  }

  void wolvesChoose(Player victim) {
    if (_phase is! WolvesTurn || !victim.alive || victim.isWolf) return;
    _victim = victim;
    _next(after: _Step.wolves);
  }

  /// [heal] saves the wolves' victim; [poison] kills someone else.
  void witchDone({bool heal = false, Player? poison}) {
    final phase = _phase;
    if (phase is! WitchTurn) return;
    if (heal && phase.canHeal && _victim != null) {
      _healLeft = false;
      _victim = null;
    }
    Player? poisoned;
    if (poison != null && phase.canPoison && poison.alive) {
      _poisonLeft = false;
      poisoned = poison;
    }
    _dawn(poisoned);
  }

  void _next({required _Step? after}) {
    const order = _Step.values;
    final from = after == null ? 0 : order.indexOf(after) + 1;
    for (var i = from; i < order.length; i++) {
      if (_wakes(order[i])) {
        _pending = order[i];
        final sleep = after == null
            ? "Le village s'endort. Tout le monde ferme les yeux. "
            : '${_sleepLine(after)} ';
        _go(Interlude('$sleep${_wakeLine(order[i])}'));
        return;
      }
    }
    _dawn(null);
  }

  bool _wakes(_Step step) => switch (step) {
    _Step.cupid =>
      _night == 1 && _loverA == null && _aliveWith(RoleId.cupid) != null,
    _Step.lovers => _night == 1 && _loverA != null,
    _Step.seer => _aliveWith(RoleId.seer) != null,
    _Step.wolves => alive.any((p) => p.isWolf),
    _Step.witch =>
      _aliveWith(RoleId.witch) != null && (_healLeft || _poisonLeft),
  };

  Phase _turnFor(_Step step) => switch (step) {
    _Step.cupid => const CupidTurn(),
    _Step.lovers => LoversTurn(_loverA!, _loverB!),
    _Step.seer => SeerTurn(_aliveWith(RoleId.seer)!),
    _Step.wolves => const WolvesTurn(),
    _Step.witch => WitchTurn(
      witch: _aliveWith(RoleId.witch)!,
      victim: _victim,
      canHeal: _healLeft && _victim != null,
      canPoison: _poisonLeft,
    ),
  };

  static String _wakeLine(_Step step) => switch (step) {
    _Step.cupid => 'Cupidon, ouvre les yeux. Prends le téléphone et choisis les deux amoureux.',
    _Step.lovers => 'Les amoureux, ouvrez les yeux et regardez le téléphone.',
    _Step.seer => 'Voyante, ouvre les yeux. Prends le téléphone et choisis un joueur à espionner.',
    _Step.wolves => 'Loups-garous, ouvrez les yeux. Mettez-vous d\'accord et choisissez votre victime.',
    _Step.witch => 'Sorcière, ouvre les yeux. Prends le téléphone.',
  };

  static String _sleepLine(_Step step) => switch (step) {
    _Step.cupid => 'Cupidon, ferme les yeux.',
    _Step.lovers => 'Les amoureux, fermez les yeux.',
    _Step.seer => 'Voyante, ferme les yeux.',
    _Step.wolves => 'Loups-garous, fermez les yeux.',
    _Step.witch => 'Sorcière, ferme les yeux.',
  };

  void _dawn(Player? poisoned) {
    final deaths = <Death>[];
    final victim = _victim;
    if (victim != null) _kill(victim, DeathCause.wolves, deaths);
    if (poisoned != null) _kill(poisoned, DeathCause.poison, deaths);
    _victim = null;
    _resumeToDay = true;
    _go(Announcement(AnnouncementKind.dawn, deaths));
  }

  // ------------------------------------------------------------------ day

  /// Deaths have been told: the hunter shoots, or the game goes on.
  void announcementDone() {
    final phase = _phase;
    if (phase is! Announcement) return;
    final hunter = phase.deaths
        .map((d) => d.player)
        .where((p) => p.has(RoleId.hunter))
        .firstOrNull;
    if (hunter != null && !_hunterShot) {
      _go(HunterTurn(hunter));
      return;
    }
    final winner = this.winner;
    if (winner != null) {
      _go(GameOver(winner));
    } else if (_resumeToDay) {
      _go(Debate(_night));
    } else {
      _night++;
      _go(Nightfall(_night));
    }
  }

  void hunterShoots(Player target) {
    if (_phase is! HunterTurn || !target.alive) return;
    _hunterShot = true;
    final deaths = <Death>[];
    _kill(target, DeathCause.hunter, deaths);
    _go(Announcement(AnnouncementKind.hunter, deaths));
  }

  void startVote() {
    final phase = _phase;
    if (phase is! Debate) return;
    _go(VoteTurn(phase.day));
  }

  /// The village's choice, or `null` when nobody is eliminated.
  void villageVotes(Player? target) {
    if (_phase is! VoteTurn) return;
    final deaths = <Death>[];
    if (target != null && target.alive) {
      _kill(target, DeathCause.vote, deaths);
    }
    _resumeToDay = false;
    _go(Announcement(AnnouncementKind.vote, deaths));
  }

  // ---------------------------------------------------------------- rules

  void _kill(Player p, DeathCause cause, List<Death> deaths) {
    if (!p.alive) return;
    p.alive = false;
    deaths.add(Death(p, cause));
    if (isLover(p)) {
      final other = p == _loverA ? _loverB! : _loverA!;
      _kill(other, DeathCause.heartbreak, deaths);
    }
  }

  /// Who has won, or `null` while the game goes on.
  Winner? get winner {
    final living = alive.toList();
    if (living.isEmpty) return Winner.nobody;
    final a = _loverA, b = _loverB;
    if (a != null &&
        b != null &&
        living.length == 2 &&
        a.alive &&
        b.alive &&
        a.isWolf != b.isWolf) {
      return Winner.lovers;
    }
    final wolves = living.where((p) => p.isWolf).length;
    if (wolves == 0) return Winner.village;
    if (wolves == living.length) return Winner.wolves;
    return null;
  }

  /// Whether [p] is on the winning side.
  bool won(Player p, Winner w) => switch (w) {
    Winner.village => !p.isWolf && !(_mixedLovers && isLover(p)),
    Winner.wolves => p.isWolf && !(_mixedLovers && isLover(p)),
    Winner.lovers => isLover(p),
    Winner.nobody => false,
  };

  bool get _mixedLovers =>
      _loverA != null && _loverA!.isWolf != _loverB!.isWolf;

  void _go(Phase phase) {
    _phase = phase;
    notifyListeners();
  }
}
