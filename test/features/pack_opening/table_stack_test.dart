import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/core/theme/rare_roll_theme.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';
import 'package:rareroll/features/pack_opening/views/game_screen.dart';
import 'package:rareroll/features/pack_opening/views/widgets/collectible_card.dart';

import 'test_catalog.dart';

void main() {
  final pile = find.byKey(const ValueKey('reveal-stack'));
  Finder faces() =>
      find.descendant(of: pile, matching: find.byType(CollectibleCard));

  Future<PackViewModel> show(WidgetTester tester, PackGame game) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final vm = PackViewModel(game: game);
    addTearDown(vm.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: RareRollTheme.dark,
        home: GameScreen(viewModel: vm),
      ),
    );
    await tester.pumpAndSettle();
    return vm;
  }

  void open(PackViewModel vm) {
    expect(vm.canTap, isTrue);
    for (var i = 0; i < 10; i++) {
      vm.tapPack();
    }
  }

  for (final count in [0, 1, 2, 7]) {
    testWidgets('$count unsold copies render ${count.clamp(0, 2)} pile faces', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        final game = PackGame(catalog: testCatalog(1000));
        game.loadFromJson(
          game.toJson()..['ownedCards'] = {'pocket_sprout': count},
        );
        final vm = await show(tester, game);
        expect(vm.ownedCardTotal, count);
        if (count == 0) {
          expect(pile, findsNothing);
          expect(find.bySemanticsLabel(RegExp('View finds')), findsNothing);
        } else {
          expect(faces(), findsNWidgets(count.clamp(0, 2)));
          expect(
            find.bySemanticsLabel(
              'View finds, $count ${count == 1 ? 'card' : 'cards'}',
            ),
            findsOneWidget,
          );
          if (count >= 2) {
            final back = tester.getCenter(
              find.byKey(const ValueKey('table-card-0')),
            );
            final front = tester.getCenter(
              find.byKey(const ValueKey('table-card-1')),
            );
            expect(front.dx - back.dx, 14);
            expect(front.dy - back.dy, 6);
          }
        }
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    });
  }

  testWidgets(
    'separate openings accumulate; sales remove faces and hitbox; next reveal restores them',
    (tester) async {
      final game = PackGame(catalog: testCatalog(1000));
      final vm = await show(tester, game);
      final anchor = tester.getRect(find.byKey(const ValueKey('pack-anchor')));
      open(vm);
      await tester.pumpAndSettle();
      expect(faces(), findsOneWidget);
      open(vm);
      await tester.pumpAndSettle();
      expect(vm.lastRewards, hasLength(1));
      expect(faces(), findsNWidgets(2));
      expect(vm.ownedCardTotal, 2);

      vm.sellOne(vm.ownedCards.first.id);
      await tester.pump();
      expect(faces(), findsOneWidget);
      expect(vm.ownedCardTotal, 1);
      vm.sellAll();
      await tester.pump();
      expect(
        vm.lastRewards,
        isNotEmpty,
      ); // Historical result is intentionally retained.
      expect(pile, findsNothing);
      expect(find.byKey(const ValueKey('table-card-0')), findsNothing);
      expect(tester.getRect(find.byKey(const ValueKey('pack-anchor'))), anchor);

      await tester.tap(find.text('Collection'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Packs'));
      await tester.pumpAndSettle();
      expect(pile, findsNothing);
      open(vm);
      await tester.pumpAndSettle();
      expect(faces(), findsOneWidget);
      expect(tester.getRect(find.byKey(const ValueKey('pack-anchor'))), anchor);

      final restored = PackGame(catalog: testCatalog(1000));
      restored.loadFromJson(game.toJson());
      await tester.pumpWidget(const SizedBox.shrink());
      final reloaded = await show(tester, restored);
      expect(reloaded.lastRewards, isEmpty);
      expect(faces(), findsOneWidget);
      reloaded.sellOne(reloaded.ownedCards.single.id);
      await tester.pump();
      expect(pile, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'selling during a reveal cancels sold artwork without replaying rewards',
    (tester) async {
      final vm = await show(tester, PackGame(catalog: testCatalog(1000)));
      open(vm);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      expect(find.byKey(const ValueKey('table-card-0')), findsOneWidget);
      vm.sellAll();
      final balance = vm.coins;
      await tester.pump();
      expect(find.byKey(const ValueKey('table-card-0')), findsNothing);
      expect(pile, findsNothing);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      expect(vm.coins, balance);
      expect(vm.packsOpened, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
