import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:loup_garou/features/game/domain/game.dart';
import 'package:loup_garou/features/game/domain/setup.dart';
import 'package:loup_garou/features/roles/data/role_catalog.dart';
import 'package:loup_garou/features/roles/domain/role.dart';

Game gameOf(List<RoleId> roles) => Game(
  seats: [
    for (var i = 0; i < roles.length; i++)
      (name: 'J$i', role: RoleCatalog.byId(roles[i])),
  ],
);

/// Skips the pause read aloud before a night turn.
void wake(Game g) {
  expect(g.phase, isA<Interlude>());
  g.endInterlude();
}

void main() {
  const w = RoleId.werewolf, v = RoleId.villager;

  test('a night with only wolves: the victim dies at dawn', () {
    final g = gameOf([w, v, v, v]);
    g.beginNight();
    wake(g);
    expect(g.phase, isA<WolvesTurn>());
    g.wolvesChoose(g.players[1]);
    final dawn = g.phase as Announcement;
    expect(dawn.kind, AnnouncementKind.dawn);
    expect(dawn.deaths.single.player, g.players[1]);
    g.announcementDone();
    expect(g.phase, isA<Debate>());
  });

  test('wolves cannot eat a wolf', () {
    final g = gameOf([w, w, v, v, v]);
    g.beginNight();
    wake(g);
    g.wolvesChoose(g.players[1]);
    expect(g.phase, isA<WolvesTurn>());
  });

  test('roles wake in order on the first night', () {
    final g = gameOf([w, RoleId.cupid, RoleId.seer, RoleId.witch, v]);
    g.beginNight();
    wake(g);
    expect(g.phase, isA<CupidTurn>());
    g.chooseLovers(g.players[0], g.players[4]);
    wake(g);
    expect(g.phase, isA<LoversTurn>());
    g.loversSeen();
    wake(g);
    expect(g.phase, isA<SeerTurn>());
    g.seerLooksAt(g.players[0]);
    expect((g.phase as SeerVision).target.role.id, w);
    g.seerDone();
    wake(g);
    expect(g.phase, isA<WolvesTurn>());
    g.wolvesChoose(g.players[2]);
    wake(g);
    final witch = g.phase as WitchTurn;
    expect(witch.victim, g.players[2]);
    expect(witch.canHeal, isTrue);
  });

  test('the witch saves the victim and poisons someone else', () {
    final g = gameOf([w, RoleId.witch, v, v, v]);
    g.beginNight();
    wake(g);
    g.wolvesChoose(g.players[2]);
    wake(g);
    g.witchDone(heal: true, poison: g.players[3]);
    final dawn = g.phase as Announcement;
    expect(dawn.deaths.map((d) => d.player), [g.players[3]]);
    expect(dawn.deaths.single.cause, DeathCause.poison);
    expect(g.healLeft, isFalse);
    expect(g.poisonLeft, isFalse);
  });

  test('a witch with no potion left is not woken', () {
    final g = gameOf([w, RoleId.witch, v, v, v, v]);
    g.beginNight();
    wake(g);
    g.wolvesChoose(g.players[2]);
    wake(g);
    g.witchDone(heal: true, poison: g.players[3]);
    g.announcementDone();
    g.startVote();
    g.villageVotes(null);
    g.announcementDone();
    expect(g.phase, isA<Nightfall>());
    expect(g.night, 2);
    g.beginNight();
    wake(g);
    g.wolvesChoose(g.players[4]);
    expect(g.phase, isA<Announcement>());
  });

  test('lovers die together', () {
    final g = gameOf([w, RoleId.cupid, v, v, v]);
    g.beginNight();
    wake(g);
    g.chooseLovers(g.players[2], g.players[3]);
    wake(g);
    g.loversSeen();
    wake(g);
    g.wolvesChoose(g.players[2]);
    final dawn = g.phase as Announcement;
    expect(dawn.deaths.map((d) => d.player), [g.players[2], g.players[3]]);
    expect(dawn.deaths.last.cause, DeathCause.heartbreak);
  });

  test('the hunter shoots when he dies, then the game goes on', () {
    final g = gameOf([w, w, RoleId.hunter, v, v, v, v]);
    g.beginNight();
    wake(g);
    g.wolvesChoose(g.players[2]);
    g.announcementDone();
    expect(g.phase, isA<HunterTurn>());
    g.hunterShoots(g.players[0]);
    final shot = g.phase as Announcement;
    expect(shot.kind, AnnouncementKind.hunter);
    g.announcementDone();
    expect(g.phase, isA<Debate>());
  });

  test('the village wins when the last wolf is voted out', () {
    final g = gameOf([w, v, v, v]);
    g.beginNight();
    wake(g);
    g.wolvesChoose(g.players[1]);
    g.announcementDone();
    g.startVote();
    g.villageVotes(g.players[0]);
    g.announcementDone();
    expect((g.phase as GameOver).winner, Winner.village);
    expect(g.won(g.players[1], Winner.village), isTrue);
    expect(g.won(g.players[0], Winner.village), isFalse);
  });

  test('wolves win when only wolves are left', () {
    final g = gameOf([w, w, v, v, v]);
    g.beginNight();
    wake(g);
    g.wolvesChoose(g.players[2]);
    g.announcementDone();
    g.startVote();
    g.villageVotes(g.players[3]);
    g.announcementDone();
    g.beginNight();
    wake(g);
    g.wolvesChoose(g.players[4]);
    g.announcementDone();
    expect((g.phase as GameOver).winner, Winner.wolves);
  });

  test('a wolf and a villager in love win as the last two', () {
    final g = gameOf([w, RoleId.cupid, v, v]);
    g.beginNight();
    wake(g);
    g.chooseLovers(g.players[0], g.players[2]);
    wake(g);
    g.loversSeen();
    wake(g);
    g.wolvesChoose(g.players[3]);
    g.announcementDone();
    g.startVote();
    g.villageVotes(g.players[1]);
    g.announcementDone();
    expect((g.phase as GameOver).winner, Winner.lovers);
  });

  group('Composition', () {
    test('suggests a playable deck for every table size', () {
      for (var n = Composition.minPlayers; n <= Composition.maxPlayers; n++) {
        final c = Composition.suggested(n);
        expect(c.problem(n), isNull, reason: '$n players');
        final deck = c.deal(n, math.Random(n));
        expect(deck, hasLength(n));
        expect(deck.where((r) => r.id == RoleId.werewolf), hasLength(c.wolves));
      }
    });

    test('refuses too many wolves', () {
      expect(const Composition(wolves: 3, specials: {}).problem(6), isNotNull);
    });
  });
}
