import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/core/theme/rare_roll_theme.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';
import 'package:rareroll/features/pack_opening/views/collection_screen.dart';
import 'package:rareroll/features/pack_opening/views/game_screen.dart';

import 'test_catalog.dart';

void main() {
  for (final scenario in [
    (const Size(320, 568), 2.0),
    (const Size(390, 844), 1.0),
    (const Size(412, 915), 2.0),
    (const Size(360, 640), 1.0),
    (const Size(430, 932), 2.0),
  ]) {
    testWidgets(
      'all redesigned destinations fit ${scenario.$1} at ${scenario.$2}x text',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = scenario.$1;
        tester.platformDispatcher.textScaleFactorTestValue = scenario.$2;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final game = PackGame(catalog: testCatalog(2000));
        final state = game.toJson()
          ..['ownedCards'] = {'pocket_sprout': 2}
          ..['discovered'] = ['pocket_sprout'];
        game.loadFromJson(state);
        game.helpers.award('golden_dealer');
        game.buyPack('basic');
        game.tap();
        final vm = PackViewModel(game: game);
        addTearDown(vm.dispose);
        final coins = vm.coins;
        await tester.pumpWidget(
          MaterialApp(
            theme: RareRollTheme.dark,
            home: GameScreen(viewModel: vm),
          ),
        );
        await tester.pumpAndSettle();
        for (final destination in [
          'Upgrades',
          'Collection',
          'Special Cards',
          'Packs',
        ]) {
          await tester.tap(find.text(destination));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: destination);
          expect(vm.coins, coins);
          expect(vm.progress, 1);
          expect(vm.packTotal, 1);
        }
        expect(find.byType(NavigationRail), findsNothing);
      },
    );
  }

  testWidgets(
    'album detail sells copies and keeps the discovery after the last sale',
    (tester) async {
      final game = PackGame();
      game.loadFromJson(
        game.toJson()
          ..['ownedCards'] = {'pocket_sprout': 2}
          ..['discovered'] = ['pocket_sprout'],
      );
      final vm = PackViewModel(game: game);
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: RareRollTheme.dark,
          home: CollectionScreen(viewModel: vm),
        ),
      );
      await tester.ensureVisible(find.text('Owned'));
      await tester.tap(find.text('Owned'));
      await tester.pumpAndSettle();
      final card = find.byKey(const ValueKey('collection-pocket_sprout'));
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();
      final sell = find.byKey(const ValueKey('collection-sell-pocket_sprout'));
      await tester.ensureVisible(sell);
      await tester.tap(sell);
      await tester.pumpAndSettle();
      expect(vm.ownedCount('pocket_sprout'), 1);
      await tester.tap(sell);
      await tester.pumpAndSettle();
      expect(vm.ownedCount('pocket_sprout'), 0);
      expect(vm.coins, 54);
      expect(vm.isDiscovered('pocket_sprout'), isTrue);
      expect(tester.widget<FilledButton>(sell).onPressed, isNull);
      await tester.tap(find.byTooltip('Close card'));
      await tester.pumpAndSettle();
      expect(
        find.text('No cards here yet. Open a pack to begin your collection.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Discovered'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('collection-pocket_sprout')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'restored inventory remains accessible and sales leave the free pack available',
    (tester) async {
      final game = PackGame();
      game.loadFromJson(
        game.toJson()
          ..['coins'] = 0
          ..['ownedCards'] = {'pocket_sprout': 1}
          ..['discovered'] = ['pocket_sprout'],
      );
      final vm = PackViewModel(game: game);
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: RareRollTheme.dark,
          home: GameScreen(viewModel: vm),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('reveal-stack')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('sell-all')));
      await tester.tap(find.byKey(const ValueKey('sell-all')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close finds'));
      await tester.pumpAndSettle();
      expect(vm.coins, 12);
      expect(vm.discoveredCount, 1);
      expect(vm.packTotal, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
