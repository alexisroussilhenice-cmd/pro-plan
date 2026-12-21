import 'package:flutter_test/flutter_test.dart';
import 'package:loup_garou/core/theme/app_theme.dart';
import 'package:loup_garou/features/game/domain/game.dart';
import 'package:loup_garou/features/game/domain/setup.dart';
import 'package:loup_garou/features/game/presentation/game_screen.dart';
import 'package:loup_garou/features/roles/data/role_catalog.dart';
import 'package:loup_garou/features/roles/domain/role.dart';
import 'package:material_ui/material_ui.dart';

/// Lets the screen transition run to its end (the sky never settles).
Future<void> advance(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('a short game is played through the screens', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final game = Game(
      seats: [
        (name: 'Léa', role: RoleCatalog.byId(RoleId.werewolf)),
        (name: 'Hugo', role: RoleCatalog.byId(RoleId.villager)),
        (name: 'Inès', role: RoleCatalog.byId(RoleId.villager)),
        (name: 'Malo', role: RoleCatalog.byId(RoleId.villager)),
      ],
    );
    addTearDown(game.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: GameScreen(
          game: game,
          narrator: Narrator.human,
          onReplay: () {},
          onHome: () {},
        ),
      ),
    );

    await tester.tap(find.text("LE VILLAGE S'ENDORT"));
    await advance(tester);
    await tester.tap(find.text('SUIVANT'));
    await advance(tester);
    expect(game.phase, isA<WolvesTurn>());

    await tester.tap(find.text('Hugo'));
    await advance(tester);
    await tester.tap(find.text('DÉVORER HUGO'));
    await advance(tester);
    expect(find.text('Le village se réveille'), findsOneWidget);

    await tester.tap(find.text('CONTINUER'));
    await advance(tester);
    await tester.tap(find.text('PASSER AU VOTE'));
    await advance(tester);
    await tester.tap(find.text('Léa'));
    await advance(tester);
    await tester.tap(find.text('ÉLIMINER LÉA'));
    await advance(tester);
    await tester.tap(find.text('CONTINUER'));
    await advance(tester);

    expect(find.text('Le village a gagné !'), findsOneWidget);
  });
}
