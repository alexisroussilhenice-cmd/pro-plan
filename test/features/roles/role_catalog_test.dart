import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:loup_garou/features/roles/data/role_catalog.dart';
import 'package:loup_garou/features/roles/domain/camp.dart';
import 'package:loup_garou/features/roles/domain/role.dart';

void main() {
  group('RoleCatalog', () {
    test('holds the 33 cards, numbered 1 to 33 in order', () {
      expect(RoleCatalog.all, hasLength(33));
      expect(
        RoleCatalog.all.map((r) => r.number),
        List.generate(33, (i) => i + 1),
      );
    });

    test('has exactly one card per RoleId', () {
      expect(RoleCatalog.all.map((r) => r.id).toSet(), RoleId.values.toSet());
    });

    test('every illustration file exists', () {
      for (final role in RoleCatalog.all) {
        expect(
          File(role.illustration).existsSync(),
          isTrue,
          reason: '${role.name}: ${role.illustration} is missing',
        );
      }
    });

    test('version 1 deals the six base roles', () {
      expect(RoleCatalog.v1.map((r) => r.id), [
        RoleId.werewolf,
        RoleId.villager,
        RoleId.seer,
        RoleId.cupid,
        RoleId.witch,
        RoleId.hunter,
      ]);
    });

    test('camps match the rulebook', () {
      Camp campOf(RoleId id) => RoleCatalog.byId(id).camp;
      expect(campOf(RoleId.werewolf), Camp.wolves);
      expect(campOf(RoleId.thief), Camp.ambiguous);
      expect(campOf(RoleId.whiteWerewolf), Camp.loner);
      expect(campOf(RoleId.gypsy), Camp.village);
    });
  });
}
