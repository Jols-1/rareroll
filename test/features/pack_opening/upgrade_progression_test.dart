import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/features/pack_opening/models/game_catalog.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/models/upgrade_catalog.dart';
import 'package:rareroll/features/pack_opening/models/stage_config.dart';
import 'package:rareroll/features/pack_opening/services/card_generator.dart';
import 'package:rareroll/features/pack_opening/services/save_repository.dart';

Map<String, dynamic> config() => {
  'schemaVersion': 1,
  'completionPercent': 70,
  'shops': [
    {
      'id': 'one',
      'name': 'First',
      'description': '',
      'upgrades': ['flat_a', 'percent_a', 'auto_a'],
    },
    {
      'id': 'two',
      'name': 'Second',
      'description': '',
      'upgrades': ['flat_b', 'auto_b', 'auto_bonus', 'chance', 'bonus'],
    },
  ],
  'definitions': [
    for (final row in [
      ['flat_a', 'tapFlat', 1.0, 2, 10, 1.0],
      ['percent_a', 'tapPercent', .1, 2, 10, 1.0],
      ['auto_a', 'autoTapper', 1.0, 2, 10, 1.0],
      ['flat_b', 'tapFlat', 2.0, 2, 10, 1.0],
      ['auto_b', 'autoTapper', 3.0, 2, 10, 1.0],
      ['auto_bonus', 'autoPercent', .1, 2, 10, 1.0],
      ['chance', 'criticalChance', 1.0, 1, 10, 1.0],
      ['bonus', 'criticalBonus', 1.0, 1, 10, 1.0],
    ])
      {
        'id': row[0],
        'name': row[0],
        'description': '',
        'type': row[1],
        'powerPerLevel': row[2],
        'maxLevel': row[3],
        'baseCost': row[4],
        'costGrowth': row[5],
        if (row[1] == 'autoTapper')
          'intervalMs': row[0] == 'auto_a' ? 1000 : 500,
      },
  ],
};
GameCatalog catalog([Map<String, dynamic>? raw]) => GameCatalog.fromJson({
  'version': 10,
  'catalog': {...GameCatalog.starter().toJson(), 'upgrades': raw ?? config()},
}, Uri.parse('https://fixture.invalid/catalog.php'));
PackGame funded([Map<String, dynamic>? raw]) {
  final game = PackGame(
    catalog: catalog(raw),
    generator: CardGenerator(random: Random(10)),
  );
  game.loadFromJson({...game.toJson(), 'coins': 1000000});
  return game;
}

void unlock(PackGame game) {
  for (final id in ['flat_a', 'percent_a', 'auto_a']) {
    expect(game.buyUpgrade(id, 10), true);
  }
}

void main() {
  test('slow tapper clocks survive manual completions and opening pauses', () {
    final raw = config();
    final auto = (raw['definitions'] as List).firstWhere(
      (d) => d['id'] == 'auto_a',
    );
    auto['intervalMs'] = 60000;
    auto['powerPerLevel'] = 10.0;
    final game = funded(raw);
    game.buyUpgrade('auto_a', 1);
    expect(game.applyAutoTap(1), false);
    while (game.canTap) {
      game.tap();
    }
    expect(game.packsOpened, 1);
    expect(game.applyAutoTap(1), false);
    game.finishOpening();
    final restored = PackGame(catalog: catalog(raw))
      ..loadFromJson(game.toJson());
    for (var i = 0; i < 58; i++) {
      restored.applyAutoTap(1);
    }
    expect(restored.progress, 0);
    restored.applyAutoTap(1);
    expect(restored.packsOpened, 2);
  });
  test('interval-based economy timing uses actual scheduled attacks', () {
    final game = funded();
    unlock(game);
    game.buyUpgrade('auto_b', 1);
    expect(game.secondsToOpen(0), closeTo(1.5, .000001));
    expect(game.secondsToOpen(4), closeTo(.75, .000001));
  });
  test(
    'shared defaults, optional historical catalog and invalid unlock paths',
    () {
      final fixture = jsonDecode(
        File('test/features/pack_opening/upgrade_contract_fixture.json')
            .readAsStringSync(),
      );
      expect(UpgradeCatalog.fromJson(fixture).shops.first.requiredMaxed, 5);
      expect(GameCatalog.starter().toJson().containsKey('upgrades'), false);
      for (final mutate in <void Function(Map<String, dynamic>)>[
        (c) => c['completionPercent'] = 0,
        (c) => (c['shops'] as List).first['upgrades'] = [],
        (c) => (c['definitions'] as List).first['costGrowth'] = 10.0,
        (c) => (c['definitions'] as List).first['maxLevel'] = 1001,
        (c) => (c['shops'] as List).last['upgrades'] = ['flat_a'],
        (c) => (c['definitions'] as List).first['type'] = 'criticalTap',
      ]) {
        final raw = config();
        mutate(raw);
        if ((raw['definitions'] as List).first['costGrowth'] == 10.0) {
          (raw['definitions'] as List).first['maxLevel'] = 1000;
        }
        expect(() => catalog(raw), throwsFormatException);
      }
    },
  );
  test(
    'ceil 70 percent, maxed upgrades only, permanent previous shop access',
    () {
      final game = funded();
      expect(game.upgrades.shops.length, 1);
      expect(game.buyUpgrade('flat_a', 1), true);
      expect(game.upgrades.shops.length, 1);
      expect(game.buyUpgrade('flat_a', 1), true);
      expect(game.buyUpgrade('percent_a', 10), true);
      expect(game.upgrades.shops.length, 1); // ceil(3 * .7) = 3
      expect(game.buyUpgrade('auto_a', 10), true);
      expect(game.upgrades.shops.length, 2);
      expect(game.buyUpgrade('flat_b', 1), true);
      expect(game.upgrades.definition('flat_a'), isNotNull);
      expect(game.tapStrength, 5);
      expect(game.effectiveTapPower, 6);
    },
  );
  test('percent bonuses from repeated types and Special Cards add', () {
    final raw = config();
    (raw['definitions'] as List).firstWhere(
      (d) => d['id'] == 'flat_b',
    )['type'] = 'tapPercent';
    (raw['definitions'] as List).firstWhere(
      (d) => d['id'] == 'flat_b',
    )['powerPerLevel'] = .2;
    final game = funded(raw);
    unlock(game);
    game.buyUpgrade('flat_b', 1);
    game.helpers.loadFrom({'swift_hand': 1});
    expect(game.effectiveTapPower, (3 * (1 + .2 + .2 + .25)).floor());
  });
  test(
    'bulk cost totals, limits, MAX, stale duplicate and no overspending',
    () {
      final game = funded();
      final before = game.coins;
      final q = game.upgradeQuote('flat_a', 10)!;
      expect(q.quantity, 2);
      expect(q.cost, 20);
      expect(game.buyUpgrade('flat_a', 10, expectedLevel: q.fromLevel), true);
      expect(game.coins, before - 20);
      expect(game.buyUpgrade('flat_a', 10, expectedLevel: q.fromLevel), false);
      expect(game.buyUpgrade('flat_a', 100), false);
      expect(game.buyUpgrade('percent_a', 3), false);
      final poor = PackGame(catalog: catalog());
      poor.loadFromJson({...poor.toJson(), 'coins': 15});
      expect(poor.buyUpgrade('flat_a', 10), false);
      expect(poor.coins, 15);
      expect(poor.upgradeQuote('flat_a', 0)!.quantity, 1);
      expect(poor.buyUpgrade('flat_a', 0), true);
      expect(poor.coins, 5);
    },
  );
  test(
    'multiple intervals, one shared bounded action and no opening carry',
    () {
      final game = funded();
      unlock(game);
      game.buyUpgrade('auto_b', 1);
      game.buyUpgrade('auto_bonus', 1);
      expect(game.autoProgressPerSecond, closeTo((2 + 6) * 1.1, 1e-9));
      expect(game.applyAutoTap(.5), true);
      expect(game.progress, 3);
      final saved = game.toJson();
      final restored = PackGame(catalog: catalog())..loadFromJson(saved);
      restored.applyAutoTap(.5);
      expect(restored.progress, 8);
      for (var i = 0; i < 50; i++) {
        restored.applyAutoTap(1);
      }
      expect(restored.packsOpened, 1);
      expect(restored.activePack, isNull);
      restored.finishOpening();
      expect(restored.progress, 0);
      expect(restored.applyAutoTap(60), false);
      expect(restored.progress, 0);
    },
  );
  test(
    'Critical Coins only sells ordinary cards, auto sell preserved, no replay',
    () {
      final game = funded();
      unlock(game);
      game.buyUpgrade('chance', 1);
      game.buyUpgrade('bonus', 1);
      final state = game.toJson()..['ownedCards'] = {'pocket_sprout': 2};
      game.loadFromJson(state);
      final before = game.coins;
      expect(game.sellAll(), true);
      expect(game.coins, before + 72);
      expect(game.lastCriticalCoins, 48);
      expect(game.sellAll(), false);
      expect(game.coins, before + 72);
      expect(game.sellOne('swift_hand'), false);
      expect(game.unlockAutoSell(), true);
      game.setAutoSellEnabled(true);
      while (game.canTap) {
        game.tap();
      }
      expect(game.lastAutoSale, greaterThan(0));
      expect(game.ownedCardTotal, 0);
      final restored = PackGame(catalog: catalog())
        ..loadFromJson(game.toJson());
      expect(restored.coins, game.coins);
      expect(restored.autoSellEnabled, true);
    },
  );
  test(
    'old saves migrate once without duplicated power, assets or preferences',
    () {
      for (var v = 1; v <= 5; v++) {
        final old = {
          'saveVersion': v,
          'coins': 99,
          'tapStrengthLevel': 4,
          'autoTapperLevel': 3,
          'autoProgress': .4,
          'stage': 4,
          'stageProgress': 2,
          'ownedCards': {'pocket_sprout': 3},
          'activePack': {'packId': 'basic', 'progress': 7},
          'helpers': {'swift_hand': 1},
          'musicVolume': .2,
          'automation': {'autoSellUnlocked': true, 'autoSellEnabled': true},
        };
        final migrated = SaveRepository.migrate(Map<String, dynamic>.from(old));
        expect(migrated['saveVersion'], SaveRepository.currentSaveVersion);
        final game = PackGame()..loadFromJson(migrated);
        expect(game.coins, 99);
        expect(game.effectiveTapPower, 6);
        expect(game.autoProgressPerSecond, 1.5);
        expect(game.ownedCount('pocket_sprout'), 3);
        expect(game.progress, 7);
        expect(game.musicVolume, .2);
        expect(game.autoSellEnabled, true);
        if (v == 5) {
          expect(game.stage, 4);
          expect(game.stageProgress, 2);
        }
        final restored = PackGame()..loadFromJson(game.toJson());
        expect(restored.effectiveTapPower, 6);
        expect(restored.autoProgressPerSecond, 1.5);
      }
    },
  );
  test(
    'catalog downgrade, removal, order and effect edits preserve frozen shops',
    () {
      final game = funded();
      unlock(game);
      game.buyUpgrade('flat_b', 1);
      final saved = game.toJson();
      final changed = config();
      (changed['definitions'] as List).first['powerPerLevel'] = .1;
      (changed['definitions'] as List).first['maxLevel'] = 1;
      changed['shops'] = (changed['shops'] as List).reversed.toList();
      final next = PackGame(catalog: catalog(changed))..loadFromJson(saved);
      expect(next.effectiveTapPower, game.effectiveTapPower);
      expect(next.upgrades.shops.length, 2);
      expect(next.upgrades.level('flat_a'), 2);
      final historical = PackGame(catalog: GameCatalog.starter())
        ..loadFromJson(saved);
      expect(historical.upgrades.definition('flat_b'), isNotNull);
      expect(historical.effectiveTapPower, game.effectiveTapPower);
    },
  );
  test('coin cap remains exact with critical sales', () {
    final game = funded();
    unlock(game);
    game.buyUpgrade('chance', 1);
    game.loadFromJson({
      ...game.toJson(),
      'coins': StageConfig.maxMoney - 1,
      'ownedCards': {'pocket_sprout': 1000000},
    });
    game.sellAll();
    expect(game.coins, StageConfig.maxMoney);
    expect(game.ownedCardTotal, 0);
  });
}
