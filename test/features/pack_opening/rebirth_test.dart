import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/features/pack_opening/models/game_catalog.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/models/prestige_config.dart';
import 'package:rareroll/features/pack_opening/services/save_repository.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';

Map<String, dynamic> copy(Map<String, dynamic> value) =>
    jsonDecode(jsonEncode(value)) as Map<String, dynamic>;
PackGame eligible({int stage = 50}) {
  final game = PackGame();
  final data = game.toJson()..remove('stageContract');
  game.loadFromJson({
    ...data,
    'stage': stage,
    'stageProgress': 0,
    'rewardedThroughStage': stage - 1,
    'activePack': null,
    'coins': 1000000,
    'packsOpened': 300,
    'helpers': {'swift_hand': 5, 'golden_dealer': 3},
    'ownedCards': {'pocket_sprout': 12},
    'discovered': ['pocket_sprout'],
    'musicVolume': .2,
    'effectsVolume': .3,
    'reducedMotion': true,
    'vibrationEnabled': true,
  });
  return game;
}

class MemorySave implements SaveRepository {
  Map<String, dynamic>? data;
  Completer<void>? gate;
  final started = Completer<void>();
  bool failAfterWrite = false;
  int clears = 0, writes = 0;
  @override
  Future<Map<String, dynamic>?> load() async =>
      data == null ? null : SaveRepository.migrate(copy(data!));
  @override
  Future<void> save(Map<String, dynamic> state) async {
    writes++;
    if (!started.isCompleted) started.complete();
    final wait = gate;
    gate = null;
    if (wait != null) await wait.future;
    data = copy(state)..['saveVersion'] = SaveRepository.currentSaveVersion;
    if (failAfterWrite) throw StateError('Unconfirmed write');
  }

  @override
  Future<void> clear() async {
    clears++;
    data = null;
  }
}

void main() {
  test(
    'missing catalog references reject before replacing permanent bonuses',
    () {
      final game = eligible()..rebirth(expectedCount: 0);
      final bad = {
        ...game.toJson(),
        'rebirth': const RebirthProgress().toJson(),
        'ownedCards': {'missing_card': 1},
      };
      expect(() => game.loadFromJson(bad), throwsFormatException);
      expect(game.rebirths.count, 1);
    },
  );
  test(
    'disposing during the durable write still commits exactly once',
    () async {
      final repo = MemorySave();
      final gate = Completer<void>();
      repo.gate = gate;
      final vm = PackViewModel(game: eligible(), saveRepository: repo);
      final transaction = vm.rebirth(expectedCount: 0);
      await repo.started.future;
      vm.dispose();
      gate.complete();
      expect(await transaction, true);
      expect(repo.data!['rebirth']['count'], 1);
      expect(repo.writes, 1);
    },
  );
  test('eligibility, exact resets, retained ownership/history/preferences and free pack', () {
    final early = eligible(stage: 49);
    expect(early.rebirth(expectedCount: 0), false);
    final game = eligible();
    expect(game.buyTapUpgrade(), true);
    expect(game.buyAutoTapper(), true);
    expect(game.unlockAutoSell(), true);
    game.setAutoSellEnabled(true);
    expect(game.rebirth(expectedCount: 1), false);
    expect(game.rebirth(expectedCount: 0), true);
    expect(game.rebirth(expectedCount: 0), false);
    expect(game.coins, 30);
    expect((game.stage, game.stageProgress), (1, 0));
    expect(game.ownedCardTotal, 0);
    expect(game.autoProgressPerSecond, 0);
    expect(game.tapStrengthLevel, 0);
    expect(game.autoSellUnlocked, false);
    expect(game.criticalCoinsChance, 0);
    expect(game.helpers.level('swift_hand'), 1);
    expect(game.helpers.level('golden_dealer'), 1);
    expect(game.helpers.has('clockwork_owl'), false);
    expect(game.isDiscovered('pocket_sprout'), true);
    expect(game.packsOpened, 300);
    expect(
      (
        game.musicVolume,
        game.effectsVolume,
        game.reducedMotion,
        game.vibrationEnabled,
      ),
      (.2, .3, true, true),
    );
    expect(game.canTap, true);
    expect(game.activePack, isNotNull);
    expect(game.storedPackTotal, 0);
    expect(game.lastRewards, isEmpty);
    expect(game.rebirths.count, 1);
    expect(game.rebirths.coins, .05);
    expect(game.rebirths.taps, .05);
    expect(game.rebirthRequirement, 75);
  });
  test(
    'repeat rebirth and offline save restore stack bonuses without replay',
    () {
      final game = eligible()..rebirth(expectedCount: 0);
      final data = game.toJson()..remove('stageContract');
      game.loadFromJson({
        ...data,
        'stage': 75,
        'rewardedThroughStage': 74,
        'activePack': null,
      });
      expect(game.rebirth(expectedCount: 1), true);
      final restored = PackGame()..loadFromJson(game.toJson());
      expect(restored.rebirths.count, 2);
      expect(restored.rebirths.coins, closeTo(.1, 1e-12));
      expect(restored.rebirthRequirement, 100);
      expect(restored.specialCardDropChance('legendary'), closeTo(.022, 1e-12));
      expect(restored.helpers.level('swift_hand'), 1);
      expect(restored.canTap, true);
      final saved = restored.toJson();
      restored.loadFromJson(saved);
      expect(restored.rebirths.count, 2);
    },
  );
  test('bonuses affect manual power, ordinary income and milestone income', () {
    final game = eligible();
    final state = game.toJson();
    game.loadFromJson({
      ...state,
      'rebirth': const RebirthProgress(
        count: 10,
        coins: .5,
        taps: .5,
        special: .2,
      ).toJson(),
    });
    expect(game.effectiveTapPower, 2); // 1 * (1 + 1.25 helper + .5)
    expect(
      game.cardSaleValue(game.catalog.card('pocket_sprout')!),
      21,
    ); // 12 * (1 + .3 + .5)
    expect(game.specialCardDropChance('legendary'), closeTo(.22, 1e-12));
    final before = game.coins;
    final milestone = game.toJson();
    milestone['stageContract'] = {
      ...Map<String, dynamic>.from(milestone['stageContract']),
      'required': 1,
      'coins': 100,
    };
    (milestone['activePack'] as Map<String, dynamic>)['progress'] =
        game.tapsRequired - 1;
    game.loadFromJson(milestone);
    expect(game.tap(), true);
    expect(game.lastMilestoneCoins, 150);
    expect(game.coins, before + 150);
  });
  test(
    'permanent acquisition bonus reaches actual rolls with a safe 100% limit',
    () {
      final game = eligible();
      final saved = game.toJson();
      saved['rebirth'] = const RebirthProgress(count: 1, special: 1).toJson();
      (saved['activePack'] as Map<String, dynamic>)['progress'] =
          game.tapsRequired - 1;
      game.loadFromJson(saved);
      expect(game.specialCardDropChance('legendary'), 1);
      game.tap();
      expect(game.lastHelper, isNotNull);
    },
  );
  test(
    'limits, optional catalogs, changed CMS values and all historical versions',
    () {
      expect(GameCatalog.starter().toJson().containsKey('prestige'), false);
      expect(const PrestigeConfig().requiredStage(1000000), 1000000);
      var repeated = const RebirthProgress();
      for (var i = 0; i < 60; i++) {
        repeated = repeated.earn(const PrestigeConfig());
      }
      expect(repeated.taps, 3);
      expect(repeated.coins, 3);
      final earned = const RebirthProgress(
        count: 20,
        coins: 1,
        taps: 1,
        special: .25,
      );
      expect(
        earned.earn(const PrestigeConfig(maxSpecialChanceBonus: .1)).special,
        .25,
      );
      expect(
        const RebirthProgress(special: .999)
            .earn(
              const PrestigeConfig(
                specialChanceBonus: 1,
                maxSpecialChanceBonus: 1,
              ),
            )
            .special,
        1,
      );
      for (var v = 1; v <= 6; v++) {
        final data = SaveRepository.migrate({'saveVersion': v, 'coins': 30});
        expect(data['saveVersion'], SaveRepository.currentSaveVersion);
        final game = PackGame()..loadFromJson(data);
        expect(game.rebirths.count, 0);
        expect(game.coins, 30);
      }
      for (final field in [
        'coinBonus',
        'tapBonus',
        'specialChanceBonus',
        'maxSpecialChanceBonus',
      ]) {
        expect(
          () => PrestigeConfig.fromJson({
            ...const PrestigeConfig().toJson(),
            field: -1,
          }),
          throwsFormatException,
        );
      }
    },
  );
  test(
    'serialized old save, rebirth, duplicate callback and clear cannot race',
    () async {
      final repo = MemorySave();
      final gate = Completer<void>();
      repo.gate = gate;
      final vm = PackViewModel(game: eligible(), saveRepository: repo);
      final oldSave = vm.forceSave();
      await repo.started.future;
      final transaction = vm.rebirth(expectedCount: 0);
      expect(vm.isLoading, true);
      expect(await vm.rebirth(expectedCount: 0), false);
      await vm.clearSave();
      expect(repo.clears, 0);
      gate.complete();
      await oldSave;
      expect(await transaction, true);
      expect(repo.data!['rebirth']['count'], 1);
      expect(repo.data!['stage'], 1);
      expect(await vm.rebirth(expectedCount: 0), false);
      vm.dispose();
    },
  );
  test('uncertain committed write blocks overwrite and reload recovers exactly once', () async {
    final repo = MemorySave()..failAfterWrite = true;
    final vm = PackViewModel(game: eligible(), saveRepository: repo);
    expect(await vm.rebirth(expectedCount: 0), false);
    expect(vm.saveBlocked, true);
    expect(vm.rebirthProgress.count, 0);
    await vm.forceSave();
    expect(repo.writes, 1);
    repo.failAfterWrite = false;
    await vm.loadSave();
    expect(vm.rebirthProgress.count, 1);
    expect(vm.stage, 1);
    expect(vm.saveBlocked, false);
    vm.dispose();
  });
}
