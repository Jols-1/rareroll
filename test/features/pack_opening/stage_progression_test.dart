import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rareroll/core/theme/rare_roll_theme.dart';
import 'package:rareroll/features/pack_opening/models/game_catalog.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/models/stage_config.dart';
import 'package:rareroll/features/pack_opening/services/card_generator.dart';
import 'package:rareroll/features/pack_opening/services/save_repository.dart';
import 'package:rareroll/features/pack_opening/services/catalog_repository.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';
import 'package:rareroll/features/pack_opening/views/game_screen.dart';

Map<String, dynamic> rules() => {
  ...StageConfig.defaults(),
  'ranges': [
    {
      'from': 1,
      'to': StageConfig.maxStage,
      'packs': {'base': 2, 'growth': 0, 'cap': 2},
      'durability': {'base': 1, 'growth': 1, 'cap': 10},
      'rewards': {'base': 1, 'growth': 1, 'cap': 5},
    },
  ],
  'packUnlocks': {
    'beginner': 1,
    'basic': 2,
    'advanced': 3,
    'premium': 4,
    'legendary': 5,
  },
  'milestones': [
    {
      'stage': 1,
      'coins': 50,
      'cards': {'pocket_sprout': 2},
    },
  ],
};

GameCatalog catalog([Map<String, dynamic>? config]) => GameCatalog.fromJson({
  'version': 9,
  'catalog': {...GameCatalog.starter().toJson(), 'stages': config ?? rules()},
}, Uri.parse('https://fixture.invalid/catalog.php'));

void complete(PackGame game) {
  final before = game.packsOpened;
  while (game.canTap) {
    game.tap();
  }
  expect(game.packsOpened, before + 1);
}

void main() {
  test('automation commits stage rewards once and caps coins safely', () {
    final game = PackGame(catalog: catalog());
    game.loadFromJson({
      ...game.toJson(),
      'coins': StageConfig.maxMoney - 1,
      'autoTapperLevel': 1,
    });
    for (var pack = 0; pack < 2; pack++) {
      while (game.canTap) {
        game.applyAutoTap(1);
      }
      if (pack == 0) game.finishOpening();
    }
    expect(game.stage, 2);
    expect(game.coins, StageConfig.maxMoney);
    final count = game.ownedCardTotal;
    expect(game.applyAutoTap(1), isFalse);
    expect(game.stageProgress, 0);
    expect(game.ownedCardTotal, count);
    final restored = PackGame(catalog: catalog())..loadFromJson(game.toJson());
    expect(restored.stage, 2);
    expect(restored.coins, StageConfig.maxMoney);
  });
  for (final size in [const Size(320, 568), const Size(390, 844)]) {
    testWidgets('stage HUD preserves anchor through completion at $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final config = rules();
      (config['ranges'] as List).first['packs'] = {
        'base': 1,
        'growth': 0,
        'cap': 1,
      };
      final game = PackGame(catalog: catalog(config));
      final vm = PackViewModel(game: game)..setReducedMotion(true);
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: RareRollTheme.dark,
          home: GameScreen(viewModel: vm),
        ),
      );
      final anchor = tester.getCenter(
        find.byKey(const ValueKey('pack-anchor')),
      );
      expect(find.text('Stage 1'), findsOneWidget);
      expect(find.text('Milestone 1'), findsOneWidget);
      for (var i = 0; i < 10; i++) {
        vm.tapPack();
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(find.text('Stage 2'), findsOneWidget);
      expect(vm.feedback!.completedStage, 1);
      expect(vm.coins, 80);
      expect(
        tester.getCenter(find.byKey(const ValueKey('pack-anchor'))),
        anchor,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
    'catalog boundary retains stage progress and frozen contract, then uses new next-stage rules',
    (tester) async {
      final config = rules();
      final game = PackGame(catalog: catalog(config));
      game.tap();
      final next = rules();
      (next['ranges'] as List).first['packs'] = {
        'base': 10,
        'growth': 0,
        'cap': 10,
      };
      final doc = {
        'version': 10,
        'catalog': {...GameCatalog.starter().toJson(), 'stages': next},
      };
      final repo = CatalogRepository(
        endpoint: Uri.parse('https://fixture.invalid/catalog.php'),
        client: MockClient(
          (_) async => http.Response(
            jsonEncode(doc),
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );
      final vm = PackViewModel(game: game, repository: repo)
        ..setReducedMotion(true);
      addTearDown(vm.dispose);
      await tester.runAsync(vm.synchronizeCatalog);
      expect(vm.stage, 1);
      expect(vm.stageProgress, 0);
      expect(vm.progress, 1);
      while (vm.canTap) {
        vm.tapPack();
      }
      await tester.pump(const Duration(milliseconds: 1));
      expect(vm.stage, 1);
      expect(vm.stageProgress, 1);
      expect(vm.stageRequired, 2);
      while (vm.canTap) {
        vm.tapPack();
      }
      await tester.pump(const Duration(milliseconds: 1));
      expect(vm.stage, 2);
      expect(vm.stageRequired, 10);
      expect(vm.coins, 80);
    },
  );

  test(
    'pack transaction advances once and grants deterministic milestone once',
    () {
      final game = PackGame(
        catalog: catalog(),
        generator: CardGenerator(random: Random(7)),
      );
      expect(game.stage, 1);
      expect(game.activePack!.id, 'beginner');
      complete(game);
      expect(game.stageProgress, 1);
      expect(game.stage, 1);
      game.finishOpening();
      complete(game);
      expect(game.stage, 2);
      expect(game.stageProgress, 0);
      expect(game.coins, 80);
      expect(game.ownedCardTotal, 4);
      expect(game.lastCompletedStage, 1);
      expect(game.lastMilestoneCoins, 50);
      expect(game.tap(), false);
      game.finishOpening();
      expect(game.finishOpening(), false);
      expect(game.coins, 80);
      final restored = PackGame(catalog: catalog())
        ..loadFromJson(game.toJson());
      expect(restored.coins, 80);
      expect(restored.stage, 2);
      expect(restored.ownedCardTotal, 4);
    },
  );

  test('restart during committed opening skips presentation without rewards or stage replay', () {
    final config = rules();
    ((config['ranges'] as List).first['packs'] as Map)['base'] = 1;
    final c = catalog(config);
    final game = PackGame(catalog: c);
    complete(game);
    final before = game.toJson();
    expect(before['openingPending'], true);
    final restored = PackGame(catalog: c)
      ..loadFromJson(jsonDecode(jsonEncode(before)) as Map<String, dynamic>);
    expect(restored.stage, 2);
    expect(restored.stageProgress, 0);
    expect(restored.coins, game.coins);
    expect(restored.ownedCards, game.ownedCards);
    expect(restored.openingPending, false);
    expect(restored.lastCompletedStage, null);
  });

  test('eligibility combines unlocks, range pools and explicit weights', () {
    final config = rules();
    config['overrides'] = [
      {
        'stage': 2,
        'eligiblePacks': ['basic'],
        'spawnWeights': {'basic': 7.5},
      },
    ];
    final c = catalog(config);
    expect(c.stages.pool(c.packs, 1).map((p) => p.pack.id), ['beginner']);
    expect(c.stages.pool(c.packs, 2).single.weight, 7.5);
    expect(c.stages.pool(c.packs, 2).single.pack.id, 'basic');
    expect(c.stages.pool(c.packs, 3).length, 3);
  });

  test(
    'rejects softlocks at override and unlock boundaries and malformed ranges',
    () {
      final invalid = rules();
      invalid['overrides'] = [
        {
          'stage': 2,
          'eligiblePacks': ['legendary'],
        },
      ];
      expect(() => catalog(invalid), throwsFormatException);
      final zero = rules();
      zero['overrides'] = [
        {
          'stage': 1,
          'spawnWeights': {'beginner': 0},
        },
      ];
      expect(() => catalog(zero), throwsFormatException);
      final gap = rules();
      (gap['ranges'] as List).first['from'] = 2;
      expect(() => catalog(gap), throwsFormatException);
    },
  );

  test('scaled durability, count and current stage contract survive updated configuration', () {
    final game = PackGame(catalog: catalog());
    complete(game);
    game.finishOpening();
    complete(game);
    game.finishOpening();
    final active = game.activePack!;
    game.tap();
    final saved = game.toJson();
    final changed = rules();
    (changed['ranges'] as List).first['durability'] = {
      'base': 20,
      'growth': 0,
      'cap': 20,
    };
    (changed['ranges'] as List).first['packs'] = {
      'base': 50,
      'growth': 0,
      'cap': 50,
    };
    final restored = PackGame(catalog: catalog(changed))..loadFromJson(saved);
    expect(restored.activePack!.tapsRequired, active.tapsRequired);
    expect(restored.activePack!.minCards, active.minCards);
    expect(restored.stageRequired, 2);
    expect(restored.progress, 1);
    expect(catalog(changed).stageConfig!.toJson(), changed);
  });

  test('v1-v4 migration adds stage one without replaying lifetime openings or losing data', () {
    for (var version = 1; version <= 4; version++) {
      final save = {
        'saveVersion': version,
        'coins': 321,
        'packsOpened': 999,
        'activePack': {'packId': 'beginner', 'progress': 7},
        'ownedCards': {'pocket_sprout': 9},
        'discovered': ['pocket_sprout'],
        'tapStrengthLevel': 2,
        'musicVolume': .2,
      };
      final migrated = SaveRepository.migrate(Map<String, dynamic>.from(save));
      final game = PackGame(catalog: catalog())..loadFromJson(migrated);
      expect(migrated['saveVersion'], SaveRepository.currentSaveVersion);
      expect(game.stage, 1);
      expect(game.stageProgress, 0);
      expect(game.coins, 321);
      expect(game.packsOpened, 999);
      expect(game.progress, 7);
      expect(game.ownedCount('pocket_sprout'), 9);
      expect(game.tapStrengthLevel, 2);
      expect(game.musicVolume, .2);
    }
  });

  test(
    'cap scaling and terminal stage remain bounded without repeated rewards',
    () {
      final game = PackGame(catalog: catalog());
      final saved = game.toJson()
        ..['stage'] = StageConfig.maxStage
        ..['stageProgress'] = 0
        ..['rewardedThroughStage'] = StageConfig.maxStage;
      saved.remove('stageContract');
      saved['activePack'] = null;
      game.loadFromJson(saved);
      expect(game.stage, StageConfig.maxStage);
      expect(game.activePack!.maxCards, lessThanOrEqualTo(100));
      expect(game.activePack!.tapsRequired, lessThanOrEqualTo(1000000000));
      expect(
        () => game.loadFromJson({...saved, 'stageProgress': -1}),
        throwsFormatException,
      );
    },
  );
}
