import 'package:flutter/foundation.dart';

import 'camp.dart';

/// Every card of the game, in the order of the illustrated deck.
enum RoleId {
  werewolf,
  bigBadWolf,
  infectedFatherOfWolves,
  villager,
  villagerVillager,
  seer,
  cupid,
  witch,
  hunter,
  littleGirl,
  savior,
  elder,
  scapegoat,
  villageIdiot,
  twoSisters,
  threeBrothers,
  fox,
  bearTamer,
  stutteringJudge,
  rustySwordKnight,
  raven,
  pyromaniac,
  thief,
  devotedServant,
  actor,
  wildChild,
  wolfHound,
  whiteWerewolf,
  piedPiper,
  angel,
  abominableSectarian,
  gypsy,
  ruralGuard,
}

/// A playable role: what is printed on its card.
@immutable
class Role {
  const Role({
    required this.id,
    required this.number,
    required this.name,
    required this.camp,
    required this.power,
    this.availableInV1 = false,
  });

  final RoleId id;

  /// Position in the deck, from 1 to 33. Also names the illustration file.
  final int number;

  final String name;
  final Camp camp;

  /// The role's power, in one sentence.
  final String power;

  /// Whether the role can already be dealt in a game.
  final bool availableInV1;

  /// Asset path of the illustration (808×824 JPEG).
  String get illustration =>
      'assets/roles/${number.toString().padLeft(2, '0')}.jpg';

  @override
  bool operator ==(Object other) => other is Role && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Role($name)';
}
