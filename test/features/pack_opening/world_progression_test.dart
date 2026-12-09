import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/features/pack_opening/models/game_catalog.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/services/save_repository.dart';

final endpoint = Uri.parse('https://example.test/catalog.php');
Map<String, dynamic> rules() => jsonDecode(
  File('test/features/pack_opening/world_contract_fixture.json')
      .readAsStringSync(),
) as Map<String, dynamic>;
GameCatalog catalog([Map<String, dynamic>? worlds]) => GameCatalog.fromJson({
  'version': 1,
  'catalog': {...GameCatalog.starter().toJson(), 'worlds': worlds ?? rules()},
}, endpoint);
PackGame atStage(int stage, {GameCatalog? config, bool pack = false}) {
  final game = PackGame(catalog: config ?? catalog());
  final data = game.toJson()..remove('stageContract');
  game.loadFromJson({
    ...data,
    'stage': stage,
    'rewardedThroughStage': stage - 1,
    'stageProgress': 0,
    'activePack': pack ? data['activePack'] : null,
    'coins': 456,
    'packsOpened': 987,
    'helpers': {'swift_hand': 4},
    'ownedCards': {'pocket_sprout': 2},
  });
  return game;
}

void main() {
  test(
    'linear worlds retain run state and transition after opening transaction',
    () {
      final game = atStage(24);
      final state = game.toJson();
      state['stageContract'] = {
        ...state['stageContract'] as Map,
        'required': 1,
      };
      (state['activePack'] as Map)['progress'] = game.tapsRequired - 1;
      game.loadFromJson(state);
      final coins = game.coins;
      game.tap();
      expect(game.stage, 25);
      expect(game.openingPending, true);
      expect(game.currentWorld.id, 'workshop');
      expect(game.worldDiscoveries.contains('enchanted_forest'), false);
      game.finishOpening();
      expect(game.currentWorld.id, 'enchanted_forest');
      expect(game.coins, coins);
      expect(game.packsOpened, 988);
      expect(game.helpers.level('swift_hand'), 4);
      expect(game.ownedCount('pocket_sprout'), greaterThanOrEqualTo(2));
      expect(
        game.worldDiscoveries,
        containsAll(['workshop', 'enchanted_forest']),
      );
      expect(game.canTap, true);
    },
  );
  test('world pools intersect stage restrictions and use world weights', () {
    final data = rules();
    data['worlds'][1]['eligiblePacks'] = ['basic'];
    data['worlds'][1]['spawnWeights'] = {'basic': 7};
    final config = catalog(data);
    final game = atStage(25, config: config);
    expect(game.activePack!.id, 'basic');
    expect(
      config.worlds.pool(config.packs, config.stages, 25).single.weight,
      7,
    );
    final bad = rules();
    bad['worlds'][0]['eligiblePacks'] = ['legendary'];
    expect(() => catalog(bad), throwsFormatException);
  });
  test('combined scaling applies once, freezes active pack and paid queues stay original', () {
    final data = rules();
    data['worlds'][1]['durability'] = 2;
    data['worlds'][1]['coins'] = 3;
    data['worlds'][1]['eligiblePacks'] = ['beginner'];
    final game = atStage(25, config: catalog(data));
    expect(game.tapsRequired, (10 * game.stageValues.durability * 2).ceil());
    expect(game.cardSaleValue(game.catalog.card('pocket_sprout')!), 36);
    final saved = game.toJson();
    final changed = rules();
    changed['worlds'][1]['durability'] = 7;
    changed['worlds'][1]['coins'] = 9;
    final restored = PackGame(catalog: catalog(changed))..loadFromJson(saved);
    expect(restored.tapsRequired, game.tapsRequired);
    expect(restored.activePack!.coinMultiplier, 3);
    expect(restored.toJson()['activePack'], saved['activePack']);
    final queue = game.toJson();
    queue['activePack'] = null;
    queue['purchaseQueue'] = [
      {'packId': 'legendary', 'count': 2},
    ];
    game.loadFromJson(queue);
    expect(game.activePack!.id, 'legendary');
    expect(game.tapsRequired, 80);
    expect(game.activePack!.coinMultiplier, 1);
    expect(game.storedPackCount('legendary'), 1);
  });
  test('legacy migration derives reached worlds without rewards and rebirth retains discoveries', () {
    final legacy = atStage(75).toJson()..remove('worldDiscoveries');
    legacy['saveVersion'] = 7;
    final migrated = SaveRepository.migrate(legacy);
    expect(migrated['saveVersion'], 8);
    final game = PackGame(catalog: catalog())..loadFromJson(migrated);
    expect(game.stage, 75);
    expect(game.coins, 456);
    expect(game.packsOpened, 987);
    expect(game.worldDiscoveries.length, 3);
    expect(game.rebirth(expectedCount: 0), true);
    expect(game.currentWorld.id, 'workshop');
    expect(game.worldDiscoveries.length, 3);
    expect(game.rebirths.count, 1);
    expect(game.helpers.level('swift_hand'), 1);
    final restored = PackGame(catalog: catalog())..loadFromJson(game.toJson());
    expect(restored.worldDiscoveries.length, 3);
    expect(restored.rebirths.coins, .05);
    for (var v = 1; v <= 7; v++) {
      expect(SaveRepository.migrate({'saveVersion': v})['saveVersion'], 8);
    }
  });
  test(
    'historical rollback preserves lifetime IDs, bonuses and active contracts',
    () {
      final game = atStage(75);
      final saved = game.toJson();
      final historical = PackGame(catalog: GameCatalog.starter())
        ..loadFromJson(saved);
      expect(historical.worldDiscoveries, game.worldDiscoveries);
      expect(historical.toJson()['activePack'], saved['activePack']);
      expect(GameCatalog.starter().toJson().containsKey('worlds'), false);
      final changed = rules();
      changed['worlds'][1]['id'] = 'forest_v2';
      final restored = PackGame(catalog: catalog(changed))..loadFromJson(saved);
      expect(
        restored.worldDiscoveries,
        containsAll(['enchanted_forest', 'forest_v2']),
      );
    },
  );
  test(
    'invalid world contracts and future empty intersections are rejected',
    () {
      for (final mutate in <void Function(Map<String, dynamic>)>[
        (d) => d['worlds'][1]['id'] = 'workshop',
        (d) => d['worlds'][0]['startStage'] = 2,
        (d) => d['worlds'][2]['startStage'] = 25,
        (d) => d['worlds'][1]['durability'] = 0,
        (d) => d['worlds'][1]['coins'] = 101,
        (d) => d['worlds'][1]['spawnWeights'] = {'missing': 1},
        (d) => d['worlds'][1]['background'] = 'https://evil.test/a.png',
        (d) => d['worlds'][1]['private'] = 'reject',
      ]) {
        final bad = rules();
        mutate(bad);
        expect(() => catalog(bad), throwsFormatException);
      }
      final base = GameCatalog.starter().toJson();
      final stages = GameCatalog.starter().stages.toJson();
      stages['overrides'] = [
        {
          'stage': 26,
          'eligiblePacks': ['basic'],
        },
      ];
      final worlds = rules();
      worlds['worlds'][1]['eligiblePacks'] = ['beginner'];
      expect(
        () => GameCatalog.fromJson({
          'version': 1,
          'catalog': {...base, 'stages': stages, 'worlds': worlds},
        }, endpoint),
        throwsFormatException,
      );
    },
  );
  test('world coin bonuses combine with earned rebirth once, including milestone and Auto-Sell', () {
    final d = rules();
    d['worlds'][1]['eligiblePacks'] = ['beginner'];
    d['worlds'][1]['coins'] = 2;
    final game = atStage(25, config: catalog(d));
    final state = game.toJson();
    state['helpers'] = <String, int>{};
    state['rebirth'] = {'count': 1, 'coins': .05, 'taps': .05, 'special': .001};
    state['automation'] = {'autoSellUnlocked': true, 'autoSellEnabled': true};
    state['stageContract'] = {
      ...state['stageContract'] as Map,
      'required': 1,
      'coins': 100,
    };
    (state['activePack'] as Map)['progress'] = game.tapsRequired - 1;
    game.loadFromJson(state);
    expect(game.cardSaleValue(game.catalog.card('pocket_sprout')!), 25);
    final before = game.coins;
    game.tap();
    expect(game.lastMilestoneCoins, 210);
    expect(
      game.lastAutoSale,
      game.lastRewards.fold<int>(
        0,
        (n, c) => n + game.cardSaleValue(c, worldCoins: 2),
      ),
    );
    expect(game.coins - before, game.lastAutoSale + 210);
    final restored = PackGame(catalog: game.catalog)
      ..loadFromJson(game.toJson());
    expect(restored.coins, game.coins);
    expect(restored.stage, 26);
  });
  test('configured background identity survives serialization', () {
    final d = rules();
    d['worlds'][1]['background'] = '/assets/grove.svg';
    final c = catalog(d);
    expect(c.worlds.at(25).assetPath, 'assets/cards/grove.svg');
    expect(c.toJson()['worlds'], d);
  });
}
