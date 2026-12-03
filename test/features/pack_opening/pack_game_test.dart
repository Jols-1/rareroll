import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'test_catalog.dart';

import 'package:rareroll/features/pack_opening/models/card_definition.dart';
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
  test(
    'new game starts with one free pack and its entire starting balance',
    () {
      final game = PackGame(catalog: testCatalog());
      expect(game.coins, 30);
      expect(game.activePack!.id, 'beginner');
      expect(game.packTotal, 1);
      expect(game.progress, 0);
      expect(game.ownedCards, isEmpty);
      expect(game.buyPack('beginner'), false);
      expect(game.canBuy('beginner'), false);
    },
  );
  test(
    'reentrant draw actions cannot duplicate rewards or spawn a replacement',
    () {
      final generator = CountingGenerator();
      final game = PackGame(catalog: testCatalog(), generator: generator);
      generator.onDraw = () {
        expect(game.tap(), false);
        expect(game.ensurePack(), false);
        expect(game.finishOpening(), false);
        expect(game.sellAll(), false);
      };
      open(game);
      expect(generator.draws, 1);
      expect(game.packsOpened, 1);
      expect(game.coins, 30);
      expect(game.ownedCardTotal, 1);
      expect(game.tap(), false);
      expect(game.finishOpening(), true);
      expect(game.progress, 0);
    },
  );
  test('sale removes one copy once and permanently retains its discovery', () {
    final game = PackGame(
      catalog: testCatalog(),
      generator: CountingGenerator(),
    );
    open(game);
    final card = game.lastCard!;
    expect(game.sellOne(card.id), true);
    expect(game.coins, 30 + card.saleValue);
    expect(game.isDiscovered(card.id), true);
    expect(game.sellOne(card.id), false);
    expect(game.sellOne('unknown'), false);
    expect(game.sellAll(), false);
    expect(game.sellOne('swift_hand'), false);
    expect(game.ownedCardTotal, 0);
    expect(game.finishOpening(), true);
  });
  test('multiple unsold copies accumulate across free openings and sell atomically', () {
    final game = PackGame(
      catalog: testCatalog(),
      generator: CountingGenerator(),
    );
    for (var i = 0; i < 3; i++) {
      open(game);
      game.finishOpening();
    }
    final card = game.lastCard!;
    expect(game.ownedCount(card.id), 3);
    expect(game.sellOne(card.id), true);
    expect(game.saleTotal, 2 * card.saleValue);
    expect(game.sellAll(), true);
    expect(game.coins, 30 + 3 * card.saleValue);
    expect(game.sellAll(), false);
    expect(game.canTap, true);
    expect(() => game.ownedCards[card.id] = 100, throwsUnsupportedError);
  });
  test(
    'seeded rarity draws remain reproducible and exclude zero-odds rarities',
    () {
      final first = CardGenerator(random: Random(42));
      final second = CardGenerator(random: Random(42));
      final ids = <String>{};
      for (var i = 0; i < 100; i++) {
        final card = first.draw();
        expect(card.id, second.draw().id);
        ids.add(card.id);
      }
      expect(ids.length, greaterThan(1));
      expect(ids, isNot(contains('solar_relic')));
      expect(ids, isNot(contains('sunken_crown')));
    },
  );
  testWidgets(
    'controller notifies committed state and rejects actions during opening',
    (tester) async {
      final vm = PackViewModel(
        game: PackGame(catalog: testCatalog(), generator: CountingGenerator()),
      );
      addTearDown(vm.dispose);
      var notifications = 0;
      vm.addListener(() {
        notifications++;
      });
      expect(vm.buyPack('beginner'), false);
      expect(notifications, 0);
      for (var i = 0; i < 10; i++) {
        vm.tapPack();
      }
      expect(notifications, 10);
      expect(vm.ownedCardTotal, 1);
      expect(vm.coins, 30);
      vm.tapPack();
      expect(notifications, 10);
      await tester.pump(const Duration(seconds: 2));
      expect(vm.canTap, true);
      expect(notifications, 11);
    },
  );
}
