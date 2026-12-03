import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/core/theme/rare_roll_theme.dart';
import 'package:rareroll/features/pack_opening/models/game_catalog.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/models/opening_sequence.dart';
import 'package:rareroll/features/pack_opening/services/card_generator.dart';
import 'package:rareroll/features/pack_opening/services/save_repository.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';
import 'package:rareroll/features/pack_opening/views/game_screen.dart';

import 'test_catalog.dart';

void main() {
  test(
    'zero coins and repeated getters cannot charge or duplicate a free pack',
    () {
      final game = PackGame(catalog: spawnCatalog(weights: {'basic': 1}));
      game.loadFromJson({'coins': 0});
      final active = game.activePack;
      for (var i = 0; i < 100; i++) {
        expect(game.ensurePack(), false);
        expect(game.activePack, same(active));
        expect(game.packTotal, 1);
        expect(game.buyPack('basic'), false);
      }
      expect(game.coins, 0);
      expect(game.packsOpened, 0);
    },
  );

  test('seeded weighted selection ignores disabled and zero-weight packs', () {
    final catalog = spawnCatalog(
      weights: {'beginner': 1, 'basic': 3, 'legendary': 100},
      disabled: {'legendary'},
    );
    final game = PackGame(
      catalog: catalog,
      generator: CardGenerator(random: Random(8)),
    );
    final counts = <String, int>{};
    for (var i = 0; i < 10000; i++) {
      final id = game.activePack!.id;
      counts.update(id, (n) => n + 1, ifAbsent: () => 1);
      completeModel(game);
      game.finishOpening();
    }
    expect(counts.keys.toSet(), {'beginner', 'basic'});
    expect(counts['basic']! / 10000, closeTo(.75, .02));
    expect(game.coins, 530); // Provisional stage 5/10/15 milestone coins.
    expect(game.packsOpened, 10000);
  });

  test('opening transaction gates rapid/manual/auto/reentrant activation', () {
    final game = PackGame(catalog: spawnCatalog(weights: {'beginner': 1}));
    completeModel(game);
    final rewards = game.ownedCardTotal;
    for (var i = 0; i < 500; i++) {
      expect(game.tap(), false);
      expect(game.applyAutoTap(1), false);
      expect(game.ensurePack(), false);
    }
    expect(game.packsOpened, 1);
    expect(game.ownedCardTotal, rewards);
    expect(game.finishOpening(), true);
    expect(game.finishOpening(), false);
    expect(game.progress, 0);
    expect(game.canTap, true);
    expect(game.ownedCardTotal, rewards);
  });

  for (final version in [1, 2, 3, 4]) {
    test(
      'save v$version keeps paid FIFO, partial progress, assets and preferences',
      () {
        final data = <String, dynamic>{
          'saveVersion': version,
          'coins': 723,
          'activePack': {'packId': 'basic', 'progress': 7},
          'purchaseQueue': [
            {'packId': 'legendary', 'count': 2},
            {'packId': 'basic', 'count': 1},
          ],
          'ownedCards': {'pocket_sprout': 5},
          'discovered': ['moon_fragment'],
          'tapStrengthLevel': 2,
          'autoTapperLevel': 3,
          'helpers': {'swift_hand': 1},
          'musicVolume': .2,
          'effectsVolume': .7,
          'vibrationEnabled': true,
          if (version >= 3) 'reducedMotion': true,
          if (version >= 3)
            'automation': {
              'autoBuyUnlocked': true,
              'autoBuyEnabled': true,
              'autoBuyPackId': 'premium',
            },
        };
        final game = PackGame(catalog: spawnCatalog(weights: {'beginner': 1}));
        game.loadFromJson(SaveRepository.migrate(data));
        expect(game.activePack!.id, 'basic');
        expect(game.progress, 7);
        expect(game.coins, 723);
        expect(game.ownedCardTotal, 5);
        expect(
          game.discovered,
          containsAll(['pocket_sprout', 'moon_fragment']),
        );
        expect(game.tapStrengthLevel, 2);
        expect(game.autoTapperLevel, 3);
        expect(game.helpers.level('swift_hand'), 1);
        expect(game.musicVolume, .2);
        expect(game.effectsVolume, .7);
        expect(game.vibrationEnabled, true);
        for (final id in ['legendary', 'legendary', 'basic', 'beginner']) {
          completeModel(game);
          final state =
              jsonDecode(jsonEncode(game.toJson())) as Map<String, dynamic>;
          game.loadFromJson(state); // Cold restore of a committed opening.
          expect(game.activePack!.id, id);
          expect(game.progress, 0);
          expect(game.coins, 723);
        }
        expect(game.packsOpened, 4);
        if (version >= 3) {
          expect(game.toJson()['automation']['autoBuyEnabled'], true);
        }
      },
    );
  }

  test('committed reward save skips its reveal without rewarding twice', () {
    final catalog = spawnCatalog(weights: {'beginner': 1});
    final game = PackGame(catalog: catalog);
    completeModel(game);
    final restored = PackGame(catalog: catalog)..loadFromJson(game.toJson());
    expect(restored.packsOpened, 1);
    expect(restored.ownedCards, game.ownedCards);
    expect(restored.canTap, true);
    expect(restored.progress, 0);
    expect(restored.finishOpening(), false);
  });

  for (final invalid in [-1, double.infinity, '1', null, 1000001]) {
    test('invalid spawn weight $invalid rejects atomically', () {
      final data = jsonDecode(jsonEncode(GameCatalog.starter().toJson()));
      data['packs'][0]['spawnWeight'] = invalid;
      expect(
        () => GameCatalog.fromJson({
          'version': 1,
          'catalog': data,
        }, Uri.parse('https://example.test/catalog.php')),
        throwsFormatException,
      );
    });
  }
  test('all disabled or all zero weights reject the catalog', () {
    expect(() => spawnCatalog(weights: {}), throwsFormatException);
    expect(
      () => spawnCatalog(
        disabled: {'beginner', 'basic', 'advanced', 'premium', 'legendary'},
      ),
      throwsFormatException,
    );
  });

  testWidgets(
    'controller advances after reveal with unsold cards and no extra reward',
    (tester) async {
      final game = PackGame(catalog: spawnCatalog(weights: {'beginner': 1}));
      final vm = PackViewModel(game: game);
      addTearDown(vm.dispose);
      for (var i = 0; i < 10; i++) {
        vm.tapPack();
      }
      expect(vm.canTap, false);
      final duration = OpeningSequence.duration(
        vm.lastRewards,
        vm.lastFirstDiscoveries,
      );
      for (var i = 0; i < 100; i++) {
        vm.tapPack();
        vm.advanceAutomation(1);
      }
      expect(vm.packsOpened, 1);
      await tester.pump(duration - const Duration(milliseconds: 1));
      expect(vm.canTap, false);
      await tester.pump(const Duration(milliseconds: 1));
      expect(vm.canTap, true);
      expect(vm.ownedCardTotal, 1);
      expect(vm.packsOpened, 1);
      expect(vm.coins, 30);
    },
  );

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(430, 932),
  ]) {
    testWidgets(
      'portrait $size removes Shop and preserves anchor through reveal and sale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final vm = PackViewModel(
          game: PackGame(catalog: spawnCatalog(weights: {'beginner': 1})),
        );
        addTearDown(vm.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: RareRollTheme.dark,
            home: GameScreen(viewModel: vm),
          ),
        );
        await tester.pumpAndSettle();
        final anchor = tester.getRect(
          find.byKey(const ValueKey('pack-anchor')),
        );
        expect(find.text('Shop'), findsNothing);
        expect(find.textContaining('Buy Same'), findsNothing);
        for (var i = 0; i < 10; i++) {
          vm.tapPack();
        }
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(vm.canTap, true);
        expect(vm.ownedCardTotal, 1);
        expect(find.byKey(const ValueKey('reveal-stack')), findsOneWidget);
        expect(
          tester.getRect(find.byKey(const ValueKey('pack-anchor'))),
          anchor,
        );
        vm.sellAll();
        await tester.pumpAndSettle();
        expect(vm.coins, greaterThan(30));
        expect(find.byKey(const ValueKey('reveal-stack')), findsNothing);
        expect(
          tester.getRect(find.byKey(const ValueKey('pack-anchor'))),
          anchor,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
