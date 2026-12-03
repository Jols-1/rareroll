import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/core/theme/rare_roll_theme.dart';
import 'package:rareroll/features/pack_opening/models/helper_definition.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/services/card_generator.dart';
import 'package:rareroll/features/pack_opening/services/save_repository.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';
import 'package:rareroll/features/pack_opening/views/collection_screen.dart';
import 'package:rareroll/features/pack_opening/views/special_cards_screen.dart';
import 'package:rareroll/features/pack_opening/views/widgets/card_artwork.dart';
import 'package:rareroll/features/pack_opening/views/widgets/visible_game_builder.dart';

import 'test_catalog.dart';

class _BonusRoll implements Random {
  @override
  double nextDouble() => 0;
  @override
  int nextInt(int max) => 0;
  @override
  bool nextBool() => false;
}

PackGame _populated() {
  final game = PackGame(catalog: testCatalog(1000));
  game.loadFromJson(
    game.toJson()
      ..['ownedCards'] = {'pocket_sprout': 2, 'moon_fragment': 1}
      ..['discovered'] = ['pocket_sprout', 'moon_fragment']
      ..['helpers'] = {'swift_hand': 2, 'clockwork_owl': 1, 'golden_dealer': 3},
  );
  return game;
}

void main() {
  test('individual, bulk and repeated sales cannot remove Special Cards', () {
    final game = _populated();
    final levels = game.helpers.toJson();
    final originalCoins = game.coins;
    final value = game.cardSaleValue(game.catalog.card('pocket_sprout')!);
    for (final def in HelperDefinition.all) {
      expect(game.sellOne(def.id), isFalse);
    }
    expect(game.coins, originalCoins);
    expect(game.sellOne('pocket_sprout'), isTrue);
    expect(game.coins, originalCoins + value);
    final remainder = game.saleTotal;
    expect(game.sellAll(), isTrue);
    expect(game.sellAll(), isFalse);
    expect(game.coins, originalCoins + value + remainder);
    expect(game.ownedCardTotal, 0);
    expect(game.discoveredCount, 2);
    expect(game.helpers.toJson(), levels);
    final restored = PackGame(catalog: testCatalog(1000))
      ..loadFromJson(game.toJson());
    expect(restored.helpers.toJson(), levels);
    expect(restored.discoveredCount, 2);
    expect(restored.effectiveTapPower, game.effectiveTapPower);
    expect(restored.saleTotal, 0);
  });

  test('legacy helper saves keep levels, identifiers and passive effects', () {
    final game = _populated();
    final legacy = game.toJson()..['saveVersion'] = 2;
    final restored = PackGame(catalog: testCatalog(1000))
      ..loadFromJson(SaveRepository.migrate(legacy));
    expect(restored.helpers.toJson(), game.helpers.toJson());
    expect(restored.effectiveTapPower, game.effectiveTapPower);
    expect(
      restored.cardSaleValue(restored.catalog.cards.first),
      game.cardSaleValue(game.catalog.cards.first),
    );
    expect(restored.toJson()['helpers'], game.toJson()['helpers']);
    expect(restored.toJson().containsKey('specialCards'), isFalse);
  });

  test('drop-based upgrades and auto-selling retain permanent bonus cards', () {
    final game = PackGame(
      catalog: testCatalog(100000),
      generator: CardGenerator(random: _BonusRoll()),
    );
    game.unlockAutoSell();
    game.setAutoSellEnabled(true);
    for (var level = 1; level <= 5; level++) {
      stagePack(game, 'basic');
      while (game.canTap) {
        game.tap();
      }
      expect(game.helpers.level('swift_hand'), level);
      expect(game.ownedCardTotal, 0);
      expect(game.discoveredCount, 1);
      expect(game.lastHelper!.id, 'swift_hand');
      expect(game.sellOne('swift_hand'), isFalse);
      expect(game.sellAll(), isFalse);
    }
    expect(game.helpers.award('swift_hand'), isFalse);
    final inventory = game.helpers;
    for (final level in [1, 2, 3, 4, 5]) {
      inventory.loadFrom({
        for (final def in HelperDefinition.all) def.id: level,
      });
      expect(
        inventory.manualTapBonus,
        HelperDefinition.swiftHand.effectAtLevel(level),
      );
      expect(
        inventory.autoSpeedBonus,
        HelperDefinition.clockworkOwl.effectAtLevel(level),
      );
      expect(
        inventory.saleBonus,
        HelperDefinition.goldenDealer.effectAtLevel(level),
      );
      expect(
        inventory.progressReduction,
        HelperDefinition.packWhisperer.effectAtLevel(level),
      );
    }
  });

  testWidgets('a sale updates its slot without rebuilding other card artwork', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final vm = PackViewModel(game: _populated());
    addTearDown(vm.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: RareRollTheme.dark,
        home: CollectionScreen(viewModel: vm),
      ),
    );
    final moon = find.descendant(
      of: find.byKey(const ValueKey('collection-moon_fragment')),
      matching: find.byType(CardArtwork),
    );
    final art = tester.widget(moon);
    final element = tester.element(moon);
    expect(vm.sellOne('pocket_sprout'), isTrue);
    await tester.pumpAndSettle();
    expect(identical(tester.widget(moon), art), isTrue);
    expect(identical(tester.element(moon), element), isTrue);
    expect(find.text('\u00d71 owned'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'scoped selectors skip progress and catch up after visibility changes',
    (tester) async {
      final game = _populated()..buyPack('beginner');
      final vm = PackViewModel(game: game);
      addTearDown(vm.dispose);
      var builds = 0;
      Widget app(bool visible) => MaterialApp(
        home: TickerMode(
          enabled: visible,
          child: VisibleGameBuilder(
            listenable: vm,
            select: () => vm.ownedCount('pocket_sprout'),
            builder: (_) {
              builds++;
              return Text('${vm.ownedCount('pocket_sprout')}');
            },
          ),
        ),
      );
      await tester.pumpWidget(app(true));
      final initial = builds;
      vm.tapPack();
      await tester.pumpAndSettle();
      expect(builds, initial);
      vm.sellOne('pocket_sprout');
      await tester.pumpAndSettle();
      expect(builds, initial + 1);
      await tester.pumpWidget(app(false));
      final hidden = builds;
      vm.sellOne('pocket_sprout');
      await tester.pumpAndSettle();
      expect(builds, hidden);
      await tester.pumpWidget(app(true));
      expect(find.text('0'), findsOneWidget);
    },
  );

  testWidgets(
    'vault shows existing bonuses, next level, mystery and cap without sale actions',
    (tester) async {
      final game = _populated();
      game.helpers.loadFrom({'swift_hand': 2, 'clockwork_owl': 5});
      final vm = PackViewModel(game: game);
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: RareRollTheme.dark,
          home: SpecialCardsScreen(viewModel: vm),
        ),
      );
      expect(find.text('Special Cards'), findsOneWidget);
      expect(find.text('Now +50%'), findsOneWidget);
      expect(find.text('Next +75%'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Level 5 / 5 \u00b7 MAX'), 180);
      expect(find.text('Maximum level. Permanently active.'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Golden Dealer'), 180);
      expect(find.text('NOT YET FOUND'), findsWidgets);
      expect(find.textContaining('Sell one'), findsNothing);
      expect(find.textContaining('Sell All'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
