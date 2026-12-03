import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/features/pack_opening/models/game_catalog.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/services/card_generator.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';

import '../../../tool/economy_simulation.dart' show expectedProceeds;
import 'milestone_seven_test.dart' show MemorySave;
import 'test_catalog.dart';

void main() {
  test(
    'a lifecycle save during reset cannot resurrect cleared progress',
    () async {
      final repo = MemorySave()..gate = Completer<void>();
      final vm = PackViewModel(saveRepository: repo);
      addTearDown(vm.dispose);
      vm.setVibrationEnabled(true);
      final clearing = vm.clearSave();
      final lateSave = vm.forceSave();
      repo.gate!.complete();
      await Future.wait([clearing, lateSave]);
      expect(repo.state, isNull);
      expect(repo.writes.length, 1);
      expect(vm.coins, 30);
      expect(vm.packTotal, 1);
    },
  );

  test(
    'release starts with 30 coins; every tier has positive expected profit',
    () {
      final catalog = GameCatalog.starter();
      expect(PackGame().coins, 30);
      var previousProfit = 0.0;
      for (final pack in catalog.packs) {
        final profit = expectedProceeds(catalog, pack) - pack.price;
        expect(profit, greaterThan(previousProfit), reason: pack.id);
        previousProfit = profit;
      }
    },
  );

  test('20,000 free openings preserve accounting across restarts and retained inventory', () {
    final catalog = testCatalog(1000000);
    var game = PackGame(
      catalog: catalog,
      generator: CardGenerator(random: Random(19)),
    );
    var earned = 0;
    for (var i = 0; i < 20000; i++) {
      completeModel(game);
      earned += game.saleTotal;
      game.sellAll();
      game.finishOpening();
      final milestones =
          (i >= 24 ? 50 : 0) + (i >= 49 ? 150 : 0) + (i >= 74 ? 300 : 0);
      expect(game.coins, 1000000 + earned + milestones);
      expect(game.stage, 1 + (i + 1) ~/ 5);
      expect(game.packsOpened, i + 1);
      expect(game.progress, 0);
      if (i % 100 == 0) {
        game = PackGame(catalog: catalog)..loadFromJson(game.toJson());
        expect(game.packTotal, 1);
      }
    }
  });

  for (final field in [
    'ownedCards',
    'discovered',
    'activePack',
    'purchaseQueue',
  ]) {
    test('missing catalog $field preserves the entire saved state', () async {
      final original = PackGame().toJson();
      original[field] = switch (field) {
        'ownedCards' => {'removed_card': 3},
        'discovered' => ['removed_card'],
        'activePack' => {'packId': 'removed_pack', 'progress': 3},
        _ => [
          {'packId': 'removed_pack', 'count': 2},
        ],
      };
      final repo = MemorySave()..state = original;
      final vm = PackViewModel(saveRepository: repo);
      addTearDown(vm.dispose);
      await vm.loadSave();
      expect(vm.saveBlocked, isTrue);
      vm.buyPack('beginner');
      await vm.forceSave();
      expect(repo.state, same(original));
      expect(repo.writes, isEmpty);
      repo.state = PackGame().toJson();
      await vm.loadSave();
      expect(vm.saveBlocked, isFalse);
      expect(vm.coins, 30);
    });
  }

  test('recovery remains available after any minimum-value paid reward', () {
    final catalog = GameCatalog.starter();
    for (final pack in catalog.packs) {
      final eligible = catalog.cards.where(
        (card) =>
            card.packIds.contains(pack.id) &&
            (pack.odds[card.rarity.id] ?? 0) > 0,
      );
      final minimum = eligible.map((card) => card.saleValue).reduce(min);
      expect(
        minimum * pack.minCards,
        greaterThanOrEqualTo(catalog.pack('beginner')!.price),
      );
    }
  });
}
