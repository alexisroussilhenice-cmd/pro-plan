import 'package:flutter_test/flutter_test.dart';
import 'package:loup_garou/core/theme/app_theme.dart';
import 'package:loup_garou/features/reveal/domain/reveal_flow.dart';
import 'package:loup_garou/features/reveal/presentation/hold_to_reveal_card.dart';
import 'package:loup_garou/features/reveal/presentation/role_reveal_screen.dart';
import 'package:loup_garou/features/roles/data/role_catalog.dart';
import 'package:loup_garou/features/roles/domain/role.dart';
import 'package:loup_garou/features/roles/presentation/role_card.dart';
import 'package:material_ui/material_ui.dart';

/// Lets animations started by the last action run to their end.
Future<void> advance(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  // The night sky animates forever, so screens never "settle": the test
  // advances time explicitly instead of using pumpAndSettle.
  Future<RevealFlow> pumpScreen(
    WidgetTester tester, {
    required VoidCallback onFinished,
  }) async {
    final flow = RevealFlow(
      mode: DeviceMode.sharedPhone,
      players: [
        SeatedPlayer(name: 'Léa', role: RoleCatalog.byId(RoleId.witch)),
      ],
    );
    addTearDown(flow.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: RoleRevealScreen(flow: flow, onFinished: onFinished),
      ),
    );
    return flow;
  }

  testWidgets('the role stays hidden until the card is held', (tester) async {
    var finished = false;
    await pumpScreen(tester, onFinished: () => finished = true);

    // Hand-over: the role is nowhere on screen.
    expect(find.text('Léa'), findsOneWidget);
    expect(find.text('Sorcière'), findsNothing);

    await tester.tap(find.text("C'EST MOI, LÉA"));
    await advance(tester);
    expect(find.text('Sorcière'), findsNothing);

    // Hold the card: it turns over.
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(HoldToRevealCard)),
    );
    await advance(tester);
    expect(find.byType(CardBack), findsNothing);
    expect(find.text('Sorcière'), findsOneWidget);

    // Let go: it turns back.
    await gesture.up();
    await advance(tester);
    expect(find.byType(CardBack), findsOneWidget);
    expect(find.text('Sorcière'), findsNothing);

    await tester.tap(find.text('TERMINER'));
    await advance(tester);
    await tester.tap(find.text('QUE LA NUIT COMMENCE'));
    expect(finished, isTrue);
  });
}
