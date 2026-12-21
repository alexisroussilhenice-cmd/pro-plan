import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../roles/data/role_catalog.dart';
import '../../roles/domain/role.dart';

/// Who reads the night aloud.
enum Narrator {
  /// The phone speaks every line.
  app,

  /// A player reads the lines from the screen and does not play.
  human,
}

/// The special roles that can be added to a game.
const List<RoleId> specialRoles = [
  RoleId.seer,
  RoleId.witch,
  RoleId.hunter,
  RoleId.cupid,
];

/// The cards of a game: how many wolves and which special roles.
@immutable
class Composition {
  const Composition({required this.wolves, required this.specials});

  /// What most groups play with [players] players.
  factory Composition.suggested(int players) {
    final wolves = switch (players) {
      <= 5 => 1,
      <= 11 => 2,
      <= 17 => 3,
      _ => 4,
    };
    final specials = <RoleId>{
      RoleId.seer,
      if (players >= 5) RoleId.witch,
      if (players >= 6) RoleId.hunter,
      if (players >= 8) RoleId.cupid,
    };
    return Composition(wolves: wolves, specials: specials);
  }

  static const int minPlayers = 4;
  static const int maxPlayers = 18;

  final int wolves;
  final Set<RoleId> specials;

  int villagers(int players) => players - wolves - specials.length;

  /// Why these cards cannot be dealt to [players] players, or `null`.
  String? problem(int players) {
    if (players < minPlayers) return 'Il faut au moins $minPlayers joueurs.';
    if (players > maxPlayers) return '$maxPlayers joueurs au maximum.';
    if (wolves < 1) return 'Il faut au moins un loup.';
    if (wolves * 2 >= players) return 'Trop de loups pour ce village.';
    if (villagers(players) < 0) return 'Plus de rôles que de joueurs.';
    return null;
  }

  Composition copyWith({int? wolves, Set<RoleId>? specials}) => Composition(
    wolves: wolves ?? this.wolves,
    specials: specials ?? this.specials,
  );

  /// One card per player, shuffled.
  List<Role> deal(int players, [math.Random? random]) {
    assert(problem(players) == null);
    final deck = <Role>[
      for (var i = 0; i < wolves; i++) RoleCatalog.byId(RoleId.werewolf),
      for (final id in specialRoles)
        if (specials.contains(id)) RoleCatalog.byId(id),
      for (var i = 0; i < villagers(players); i++)
        RoleCatalog.byId(RoleId.villager),
    ];
    return deck..shuffle(random ?? math.Random());
  }
}
