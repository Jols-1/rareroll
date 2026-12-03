import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/services/card_generator.dart';
import 'package:rareroll/features/pack_opening/services/save_repository.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';

import 'test_catalog.dart';

class ZeroRandom implements Random {
  @override
  double nextDouble() => 0;
  @override
  int nextInt(int max) => 0;
  @override
  bool nextBool() => false;
}

PackGame gameWith(int coins) => PackGame(
  catalog: testCatalog(coins),
  generator: CardGenerator(random: ZeroRandom()),
);

class MemorySave implements SaveRepository {
  Map<String, dynamic>? state;
  final writes = <Map<String, dynamic>>[];
  Completer<void>? gate;
  bool failLoad = false;
  @override
  Future<Map<String, dynamic>?> load() async {
    if (failLoad) throw const FormatException('Unreadable save');
    return state;
  }

  @override
  Future<void> save(Map<String, dynamic> state) async {
    final snapshot = jsonDecode(jsonEncode(state)) as Map<String, dynamic>;
    await gate?.future;
    this.state = snapshot;
    writes.add(snapshot);
  }

  @override
  Future<void> clear() async {
    state = null;
  }
}

void main() {
  test(
    'upgrades may spend all coins because free spawning prevents a softlock',
    () {
      final game = gameWith(500);
      expect(game.unlockAutoSell(), true);
      expect(game.coins, 0);
      expect(game.unlockAutoSell(), false);
      expect(game.autoSellEnabled, false);
      expect(game.canTap, true);
      expect(game.unlockAutoBuy(), false);
    },
  );
  test('Auto-Sell retains old inventory and discoveries and sells only new rewards', () {
    final game = gameWith(1000);
    completeModel(game);
    final card = game.lastCard!;
    game.finishOpening();
    game.helpers.award('golden_dealer');
    game.unlockAutoSell();
    game.setAutoSellEnabled(true);
    final before = game.coins;
    completeModel(game);
    expect(game.coins, before + game.cardSaleValue(card));
    expect(game.ownedCount(card.id), 1);
    expect(game.isDiscovered(card.id), true);
    expect(game.lastAutoSale, game.cardSaleValue(card));
  });
  test(
    'multi-card auto-sale keeps every reward and the independent helper bonus',
    () {
      final game = gameWith(10000);
      game.unlockAutoSell();
      game.setAutoSellEnabled(true);
      stagePack(game, 'legendary');
      final before = game.coins;
      completeModel(game);
      expect(game.lastRewards.length, 4);
      expect(game.lastAutoSale, 48);
      expect(game.coins, before + 48);
      expect(game.lastHelper!.id, 'swift_hand');
      expect(game.helpers.level('swift_hand'), 1);
      expect(game.sellOne('swift_hand'), false);
    },
  );
  test('legacy Auto Buy settings survive without spending coins or replacing packs', () {
    final game = gameWith(10000);
    final state = game.toJson()
      ..['automation'] = {
        'autoBuyUnlocked': true,
        'autoBuyEnabled': true,
        'autoBuyPackId': 'premium',
      };
    game.loadFromJson(state);
    final before = game.coins;
    completeModel(game);
    game.finishOpening();
    expect(game.coins, before);
    expect(game.activePack!.id, 'beginner');
    expect(
      game.toJson()['automation'],
      state['automation'] is Map
          ? {
              'autoSellUnlocked': false,
              'autoSellEnabled': false,
              'autoBuyUnlocked': true,
              'autoBuyEnabled': true,
              'autoBuyPackId': 'premium',
            }
          : null,
    );
  });
  test('automatic progress rejects invalid/background gaps and stops at one opening', () {
    final game = gameWith(1000)..buyAutoTapper();
    for (final delta in [0.0, -1.0, double.nan, double.infinity, 100.0]) {
      expect(game.applyAutoTap(delta), false);
    }
    for (var i = 0; i < 100; i++) {
      game.applyAutoTap(1);
    }
    expect(game.packsOpened, 1);
    expect(game.ownedCardTotal, 1);
    expect(game.activePack, isNull);
    game.finishOpening();
    expect(game.progress, 0);
    expect(game.canTap, true);
  });
  test(
    'save writes remain serialized and clear cannot resurrect an older write',
    () async {
      final save = MemorySave()..gate = Completer<void>();
      final vm = PackViewModel(game: gameWith(1000), saveRepository: save);
      addTearDown(vm.dispose);
      vm.tapPack();
      final flush = vm.forceSave();
      await Future<void>.delayed(Duration.zero);
      final clear = vm.clearSave();
      save.gate!.complete();
      await flush;
      await clear;
      expect(save.state, isNull);
      expect(vm.packsOpened, 0);
      expect(vm.progress, 0);
      expect(vm.packTotal, 1);
    },
  );
}
