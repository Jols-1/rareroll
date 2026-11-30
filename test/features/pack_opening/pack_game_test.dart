import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/features/pack_opening/models/card_definition.dart';
import 'package:rareroll/features/pack_opening/models/game_catalog.dart';
import 'package:rareroll/features/pack_opening/models/pack_definition.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/services/card_generator.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';

class CountingGenerator extends CardGenerator {
  int draws = 0;
  void Function()? onDraw;

  @override
  CardDefinition draw([
    PackDefinition pack = PackCatalog.beginner,
    List<CardDefinition> pool = CardGenerator.cards,
  ]) {
    draws++;
    onDraw?.call();
    return CardGenerator.cards.first;
  }
}

void open(PackGame game) {
  for (var i = 0; i < 10; i++) {
    game.tap();
  }
}

void main() {
  test('new player has 30 coins and no free pack', () {
    final game = PackGame();
    expect(game.coins, 30);
    expect(game.activePack, isNull);
    expect(game.progress, 0);
    expect(game.progressFraction, 0);
    expect(game.tapsRemaining, 0);
    expect(game.packsOpened, 0);
    expect(game.lastCard, isNull);
    expect(game.ownedCards, isEmpty);
    expect(game.canBuy('beginner'), isTrue);
  });

  test('purchases stack while preserving an active pack and its progress', () {
    final game = PackGame();
    expect(game.buyPack('beginner'), isTrue);
    expect(game.coins, 20);
    expect(game.packTotal, 1);
    expect(game.storedPackCount('beginner'), 0);
    expect(game.activePack, same(PackCatalog.beginner));
    game.tap();
    expect(game.buyPack('beginner'), isTrue);
    expect(game.buyPack('beginner'), isTrue);
    for (var i = 0; i < 20; i++) {
      expect(game.buyPack('beginner'), isFalse);
    }
    expect(game.coins, 0);
    expect(game.storedPackCount('beginner'), 2);
    expect(game.progress, 1);
  });

  test('unknown packs and unaffordable tiers cannot be bought', () {
    final game = PackGame();
    for (final id in ['unknown', 'basic', 'advanced', 'premium', 'legendary']) {
      expect(game.buyPack(id), isFalse);
    }
    expect(game.coins, 30);
    expect(game.activePack, isNull);
  });

  test(
    'three paid packs advance automatically with no extra payment or reward',
    () {
      final generator = CountingGenerator();
      final game = PackGame(generator: generator);
      for (var i = 0; i < 3; i++) {
        expect(game.buyPack('beginner'), isTrue);
      }
      expect(game.coins, 0);
      expect(game.storedPacks, {'beginner': 2});
      expect(game.packTotal, 3);
      expect(() => game.storedPacks['beginner'] = 9, throwsUnsupportedError);
      expect(game.activePack!.id, 'beginner');
      expect(game.buyPack('beginner'), isFalse);
      for (var i = 0; i < 3; i++) {
        expect(game.storedPackTotal, 2 - i);
        open(game);
        expect(game.coins, 0);
        expect(generator.draws, i + 1);
        expect(game.packsOpened, i + 1);
        expect(game.packTotal, 2 - i);
        expect(game.progress, 0);
        expect(game.canTap, i < 2);
      }
      expect(game.storedPacks, isEmpty);
      expect(game.activePack, isNull);
      expect(game.tap(), isFalse);
    },
  );

  test(
    'mixed purchases open in purchase order and preserve active progress',
    () {
      final stock = GameCatalog.starter();
      final game = PackGame(
        catalog: GameCatalog(
          version: 0,
          startingCoins: 200,
          rarities: stock.rarities,
          packs: stock.packs,
          cards: stock.cards,
        ),
      );
      final vm = PackViewModel(game: game);
      addTearDown(vm.dispose);
      vm.buyPack('basic');
      vm.buyPack('beginner');
      expect(vm.activePack!.id, 'basic');
      vm.tapPack();
      vm.buyPack('basic');
      vm.buyPack('beginner');
      expect(vm.coins, 60);
      expect(vm.progress, 1);
      expect(vm.storedPackCount('basic'), 1);
      expect(vm.nextPack!.id, 'beginner');
      for (var i = 0; i < 17; i++) {
        vm.tapPack();
      }
      expect(vm.activePack!.id, 'beginner');
      expect(vm.progress, 0);
      for (var i = 0; i < 10; i++) {
        vm.tapPack();
      }
      expect(vm.activePack!.id, 'basic');
      expect(vm.tapsRequired, 18);
      expect(vm.storedPackCount('beginner'), 1);
      for (var i = 0; i < 18; i++) {
        vm.tapPack();
      }
      expect(vm.repeatPack!.id, 'basic');
      expect(vm.coins, 60);
      expect(vm.activePack!.id, 'beginner');
      expect(vm.progress, 0);
      expect(vm.storedPackTotal, 0);
      for (var i = 0; i < 10; i++) {
        vm.tapPack();
      }
      expect(vm.activePack, isNull);
      expect(vm.packTotal, 0);
      expect(vm.packsOpened, 4);
      expect(vm.coins, 60);
    },
  );

  test('insufficient funds reject purchases without losing retained cards', () {
    final game = PackGame(generator: CountingGenerator());
    for (var i = 0; i < 3; i++) {
      expect(game.buyPack('beginner'), isTrue);
      open(game);
    }
    expect(game.coins, 0);
    expect(game.buyPack('beginner'), isFalse);
    expect(game.coins, 0);
    expect(game.activePack, isNull);
    expect(game.ownedCards[CardGenerator.cards.first.id], 3);
    expect(game.sellOne(CardGenerator.cards.first.id), isTrue);
    expect(game.canBuy('beginner'), isTrue);
  });

  test('tapping without purchase never grants a reward', () {
    final generator = CountingGenerator();
    final game = PackGame(generator: generator);
    for (var i = 0; i < 1007; i++) {
      expect(game.tap(), isFalse);
    }
    expect(generator.draws, 0);
    expect(game.coins, 30);
    expect(game.progress, 0);
    expect(game.ownedCards, isEmpty);
  });

  test(
    'ten paid taps award exactly one card; no free pack or excess progress',
    () {
      final generator = CountingGenerator();
      final game = PackGame(generator: generator);
      game.buyPack('beginner');
      for (var tap = 1; tap < 10; tap++) {
        expect(game.tap(), isTrue);
        expect(game.progress, tap);
        expect(game.progressFraction, tap / 10);
        expect(game.tapsRemaining, 10 - tap);
        expect(generator.draws, 0);
      }
      game.tap();
      expect(generator.draws, 1);
      expect(game.packsOpened, 1);
      expect(game.lastCard, same(CardGenerator.cards.first));
      expect(game.ownedCards[game.lastCard!.id], 1);
      expect(game.activePack, isNull);
      expect(game.progress, 0);
      expect(game.coins, 20);
      for (var i = 0; i < 1007; i++) {
        expect(game.tap(), isFalse);
      }
      expect(generator.draws, 1);
      expect(game.packsOpened, 1);
      expect(game.buyPack('beginner'), isTrue);
      expect(game.coins, 10);
      expect(game.progress, 0);
      open(game);
      expect(generator.draws, 2);
      expect(game.ownedCards[game.lastCard!.id], 2);
    },
  );

  test('reentrant actions during a draw cannot duplicate transactions', () {
    final generator = CountingGenerator();
    final game = PackGame(generator: generator);
    generator.onDraw = () {
      expect(game.tap(), isFalse);
      expect(game.buyPack('beginner'), isFalse);
      expect(game.sellAll(), isFalse);
    };
    game.buyPack('beginner');
    open(game);
    expect(generator.draws, 1);
    expect(game.packsOpened, 1);
    expect(game.coins, 20);
  });

  test('sale removes one copy and credits configured value exactly once', () {
    final game = PackGame(generator: CountingGenerator());
    game.buyPack('beginner');
    open(game);
    final card = game.lastCard!;
    expect(game.sellOne(card.id), isTrue);
    expect(game.coins, 20 + card.saleValue);
    expect(game.ownedCards, isEmpty);
    expect(game.sellOne(card.id), isFalse);
    expect(game.sellOne('unknown'), isFalse);
    expect(game.sellAll(), isFalse);
    expect(game.coins, 20 + card.saleValue);
    expect(game.lastCard, card);
  });

  test(
    'sell one and sell all handle duplicates without discarding unsold cards',
    () {
      final game = PackGame(generator: CountingGenerator());
      for (var i = 0; i < 3; i++) {
        game.buyPack('beginner');
        open(game);
      }
      final card = game.lastCard!;
      game.sellOne(card.id);
      expect(game.ownedCards[card.id], 2);
      expect(game.saleTotal, 2 * card.saleValue);
      game.sellAll();
      expect(game.coins, 3 * card.saleValue);
      expect(game.ownedCards, isEmpty);
      expect(game.sellAll(), isFalse);
      expect(game.coins, 3 * card.saleValue);
      expect(() => game.ownedCards[card.id] = 100, throwsUnsupportedError);
    },
  );

  test('every Beginner reward finances another purchase; repeated loop stays solvent', () {
    for (final card in CardGenerator.cards) {
      expect(card.saleValue, greaterThanOrEqualTo(PackCatalog.beginner.price));
    }
    final game = PackGame(generator: CardGenerator(random: Random(42)));
    for (var i = 0; i < 100; i++) {
      final before = game.coins;
      expect(game.buyPack('beginner'), isTrue);
      open(game);
      game.sellOne(game.lastCard!.id);
      expect(game.coins, greaterThanOrEqualTo(before));
      expect(game.canBuy('beginner'), isTrue);
      expect(game.ownedCards, isEmpty);
    }
    expect(game.packsOpened, 100);
  });

  test(
    'seeded randomness is reproducible and stays in the placeholder pool',
    () {
      final first = CardGenerator(random: Random(42));
      final second = CardGenerator(random: Random(42));
      final ids = <String>{};
      for (var i = 0; i < 100; i++) {
        final card = first.draw();
        expect(card.id, second.draw().id);
        expect(CardGenerator.cards, contains(card));
        ids.add(card.id);
      }
      expect(ids.length, greaterThan(1));
      expect(ids, isNot(contains('solar_relic')));
      expect(ids, isNot(contains('sunken_crown')));
    },
  );

  test(
    'ViewModel only notifies successful actions with fully committed state',
    () {
      final vm = PackViewModel(game: PackGame(generator: CountingGenerator()));
      addTearDown(vm.dispose);
      var notifications = 0;
      vm.addListener(() {
        notifications++;
        if (notifications == 1) {
          expect(vm.coins, 20);
          expect(vm.activePack, isNotNull);
          expect(vm.packTotal, 1);
        }
        if (notifications == 11) {
          expect(vm.lastCard, isNotNull);
          expect(vm.packsOpened, 1);
          expect(vm.activePack, isNull);
          expect(vm.ownedCount(vm.lastCard!.id), 1);
        }
      });
      vm.tapPack();
      expect(vm.buySamePack(), isFalse);
      expect(notifications, 0);
      vm.buyPack('beginner');
      vm.buyPack('unknown');
      for (var i = 0; i < 10; i++) {
        vm.tapPack();
      }
      vm.tapPack();
      expect(notifications, 11);
      vm.sellOne(vm.lastCard!.id);
      vm.sellOne(vm.lastCard!.id);
      expect(notifications, 12);
      expect(vm.buySamePack(), isTrue);
      expect(vm.coins, 10 + vm.lastCard!.saleValue);
      expect(notifications, 13);
    },
  );
}
