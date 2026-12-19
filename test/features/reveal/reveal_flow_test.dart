import 'package:flutter_test/flutter_test.dart';
import 'package:loup_garou/features/reveal/domain/reveal_flow.dart';
import 'package:loup_garou/features/roles/data/role_catalog.dart';
import 'package:loup_garou/features/roles/domain/role.dart';

void main() {
  final alice = SeatedPlayer(
    name: 'Alice',
    role: RoleCatalog.byId(RoleId.seer),
  );
  final bob = SeatedPlayer(
    name: 'Bob',
    role: RoleCatalog.byId(RoleId.werewolf),
  );

  group('RevealFlow on a shared phone', () {
    test('hands the phone over before each reveal', () {
      final flow = RevealFlow(
        mode: DeviceMode.sharedPhone,
        players: [alice, bob],
      );

      expect(flow.step, isA<HandOver>());
      expect(flow.currentPlayer, alice);

      flow.confirmHandOver();
      expect(flow.step, isA<Discover>());

      flow.markSeen();
      expect(flow.step, isA<HandOver>());
      expect(flow.currentPlayer, bob);

      flow
        ..confirmHandOver()
        ..markSeen();
      expect(flow.step, isA<AllRevealed>());
      expect(flow.currentPlayer, isNull);
    });

    test('ignores actions that do not fit the current step', () {
      final flow = RevealFlow(mode: DeviceMode.sharedPhone, players: [alice])
        ..markSeen();
      expect(flow.step, isA<HandOver>(), reason: 'card not shown yet');

      flow
        ..confirmHandOver()
        ..confirmHandOver();
      expect(flow.step, isA<Discover>());
    });

    test('notifies listeners on every step change', () {
      final flow = RevealFlow(mode: DeviceMode.sharedPhone, players: [alice]);
      var notifications = 0;
      flow
        ..addListener(() => notifications++)
        ..confirmHandOver()
        ..markSeen();
      expect(notifications, 2);
    });
  });

  test('a personal phone shows the card straight away', () {
    final flow = RevealFlow(
      mode: DeviceMode.onePhonePerPlayer,
      players: [alice],
    );
    expect(flow.step, isA<Discover>());
    flow.markSeen();
    expect(flow.step, isA<AllRevealed>());
  });
}
