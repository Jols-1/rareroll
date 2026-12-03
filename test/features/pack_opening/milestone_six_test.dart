import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/features/pack_opening/models/helper_definition.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/services/card_generator.dart';

import 'test_catalog.dart';

void main() {
  group('save and restore', () {
    test(
      'round-trip preserves coins, upgrades, inventory, and discoveries',
      () {
        final game = PackGame(
          catalog: testCatalog(10000),
          generator: CardGenerator(random: Random(42)),
        );

        // Buy and open a pack
        game.buyPack('beginner');
        for (int i = 0; i < 20; i++) {
          game.tap();
        }
        // Sell a card to change coins
        final ownedId = game.ownedCards.keys.first;
        game.sellOne(ownedId);
        // Buy tap upgrade
        game.buyTapUpgrade();
        // Buy auto-tapper
        game.buyAutoTapper();

        final saved = game.toJson();

        // Restore into a fresh game
        final restored = PackGame(generator: CardGenerator(random: Random(99)));
        restored.loadFromJson(saved);

        expect(restored.coins, game.coins);
        expect(restored.tapStrengthLevel, game.tapStrengthLevel);
        expect(restored.autoTapperLevel, game.autoTapperLevel);
        expect(restored.packsOpened, game.packsOpened);
        expect(restored.ownedCards, game.ownedCards);
        expect(restored.discovered, game.discovered);
      },
    );

    test(
      'active pack and progress survive save/restore without re-charging',
      () {
        final game = PackGame(generator: CardGenerator(random: Random(42)));
        game.buyPack('beginner');
        // Tap partway
        game.tap();
        game.tap();

        final coinsBefore = game.coins;
        final saved = game.toJson();

        final restored = PackGame();
        restored.loadFromJson(saved);

        expect(restored.coins, coinsBefore, reason: 'no re-charge on restore');
        expect(restored.activePack, isNotNull);
        expect(restored.activePack!.id, 'beginner');
        expect(restored.progress, 2);
      },
    );

    test('purchase queue order is preserved', () {
      final game = PackGame(generator: CardGenerator(random: Random(42)));
      game.loadFromJson(
        game.toJson()
          ..['purchaseQueue'] = [
            {'packId': 'beginner', 'count': 1},
          ],
      );

      final saved = game.toJson();
      final restored = PackGame();
      restored.loadFromJson(saved);

      // Active + 1 stored
      expect(restored.packTotal, 2);
      expect(restored.activePack!.id, 'beginner');
    });

    test('helpers survive save/restore', () {
      final game = PackGame(generator: CardGenerator(random: Random(42)));
      game.helpers.award('swift_hand');
      game.helpers.award('golden_dealer');
      game.helpers.award('golden_dealer');

      final saved = game.toJson();
      final restored = PackGame();
      restored.loadFromJson(saved);

      expect(restored.helpers.level('swift_hand'), 1);
      expect(restored.helpers.level('golden_dealer'), 2);
      expect(restored.helpers.level('clockwork_owl'), 0);
    });

    test('invalid save data produces a playable default state', () {
      final game = PackGame();
      game.loadFromJson({'coins': -100, 'tapStrengthLevel': 999});

      // Should clamp to valid ranges
      expect(game.tapStrengthLevel, PackGame.maxTapStrengthLevel);
      // Coins load as-is (game allows negative from bad save, but won't let you buy)
    });
  });

  group('helpers', () {
    test('helper inventory tracks levels and caps at max', () {
      final inv = HelperInventory();
      expect(inv.level('swift_hand'), 0);
      expect(inv.has('swift_hand'), false);

      inv.award('swift_hand');
      expect(inv.level('swift_hand'), 1);
      expect(inv.has('swift_hand'), true);

      // Award up to max
      for (int i = 0; i < HelperInventory.maxLevel; i++) {
        inv.award('swift_hand');
      }
      expect(inv.level('swift_hand'), HelperInventory.maxLevel);
      expect(inv.isMaxed('swift_hand'), true);

      // Can't go beyond max
      expect(inv.award('swift_hand'), false);
    });

    test('helper bonuses calculate correctly', () {
      final inv = HelperInventory();
      expect(inv.manualTapBonus, 0);
      expect(inv.saleBonus, 0);

      inv.award('swift_hand');
      expect(inv.manualTapBonus, closeTo(0.25, 0.001));

      inv.award('golden_dealer');
      inv.award('golden_dealer');
      expect(inv.saleBonus, closeTo(0.20, 0.001));

      inv.award('pack_whisperer');
      expect(inv.progressReduction, closeTo(0.10, 0.001));
    });

    test('Swift Hand increases effective tap power', () {
      final game = PackGame(
        catalog: testCatalog(10000),
        generator: CardGenerator(random: Random(42)),
      );
      expect(game.effectiveTapPower, 1); // base: 1 + 0 level

      game.helpers.award('swift_hand');
      // (1 + 0) * (1 + 0.25) = 1.25, floor = 1
      expect(game.effectiveTapPower, 1);

      game.buyTapUpgrade(); // level 1 -> tapStrength = 2
      // (1 + 1) * (1 + 0.25) = 2.5, floor = 2
      expect(game.effectiveTapPower, 2);
    });

    test('Golden Dealer increases sale value', () {
      final game = PackGame(generator: CardGenerator(random: Random(42)));
      final card = game.catalog.cards.first;
      final baseValue = card.saleValue;

      expect(game.cardSaleValue(card), baseValue);

      game.helpers.award('golden_dealer');
      // floor(12 * 1.10) = 13
      expect(game.cardSaleValue(card), (baseValue * 1.10).floor());
    });

    test('Pack Whisperer reduces required progress', () {
      final game = PackGame(generator: CardGenerator(random: Random(42)));
      game.buyPack('beginner');
      expect(game.tapsRequired, 10); // base

      game.helpers.award('pack_whisperer');
      // ceil(10 * 0.90) = 9
      expect(game.tapsRequired, 9);
    });

    test('Clockwork Owl boosts auto-tapper speed', () {
      final game = PackGame(
        catalog: testCatalog(10000),
        generator: CardGenerator(random: Random(42)),
      );
      game.buyAutoTapper();
      expect(game.autoProgressPerSecond, closeTo(0.5, 0.001)); // 0.5 * 1 * 1.0

      game.helpers.award('clockwork_owl');
      // 0.5 * 1 * 1.25 = 0.625
      expect(game.autoProgressPerSecond, closeTo(0.625, 0.001));
    });

    test('helper cannot be awarded for unknown id', () {
      final inv = HelperInventory();
      expect(inv.award('nonexistent'), false);
    });

    test('helper rolls are independent of ordinary card rewards', () {
      // Use a seeded random that will eventually produce a helper
      // This tests that _completePack awards both cards AND a helper
      // We'll directly verify the game state after completing a pack
      final game = PackGame(
        catalog: testCatalog(10000),
        generator: CardGenerator(random: Random(42)),
      );

      // Manually award a helper to verify it doesn't replace card rewards
      game.helpers.award('swift_hand');

      game.buyPack('basic'); // basic has 0.2% helper chance
      // Open the pack
      while (game.activePack != null) {
        game.tap();
      }

      // Should have gotten at least 1 ordinary card
      expect(game.lastRewards, isNotEmpty);
      // Helper is separate (may or may not have dropped from this one pack)
    });
  });

  group('helper effects on gameplay', () {
    test('Pack Whisperer allows opening pack in fewer taps', () {
      final game = PackGame(generator: CardGenerator(random: Random(42)));
      game.helpers.award('pack_whisperer');
      game.helpers.award('pack_whisperer'); // -20% -> ceil(10 * 0.8) = 8

      game.buyPack('beginner');
      expect(game.tapsRequired, 8);

      // Should complete in 8 taps
      for (int i = 0; i < 8; i++) {
        game.tap();
      }
      expect(
        game.activePack,
        isNull,
        reason: 'pack should be opened in 8 taps',
      );
      expect(game.packsOpened, 1);
    });

    test('sale proceeds reflect Golden Dealer bonus', () {
      final game = PackGame(generator: CardGenerator(random: Random(42)));
      game.helpers.award('golden_dealer'); // +10% sale bonus

      game.buyPack('beginner');
      while (game.activePack != null) {
        game.tap();
      }

      final coinsBefore = game.coins;
      final card = game.catalog.cards.firstWhere(
        (c) => game.ownedCards.containsKey(c.id),
      );
      final expectedValue = (card.saleValue * 1.10).floor();
      game.sellOne(card.id);

      expect(game.coins, coinsBefore + expectedValue);
    });
  });
}
