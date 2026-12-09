// Console output is the report produced by this developer tool.
// ignore_for_file: avoid_print

import 'dart:math';
import 'dart:convert';
import 'dart:io';

import 'package:rareroll/features/pack_opening/models/game_catalog.dart';
import 'package:rareroll/features/pack_opening/models/prestige_config.dart';
import 'package:rareroll/features/pack_opening/models/helper_definition.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/models/stage_config.dart';
import 'package:rareroll/features/pack_opening/models/opening_sequence.dart';
import 'package:rareroll/features/pack_opening/models/pack_definition.dart';
import 'package:rareroll/features/pack_opening/services/card_generator.dart';

/// Ordinary-card proceeds before Helper bonuses, using the actual draw engine.
double expectedProceeds(GameCatalog catalog, PackDefinition pack) {
  var perCard = 0.0;
  for (final entry in pack.odds.entries.where((entry) => entry.value > 0)) {
    final pool = catalog.cards.where(
      (card) => card.rarity.id == entry.key && card.packIds.contains(pack.id),
    );
    final average =
        pool.fold(0, (sum, card) => sum + card.saleValue) / pool.length;
    perCard += entry.value / 100 * average;
  }
  return perCard * (pack.minCards + pack.maxCards) / 2;
}

/// Monte Carlo reward/reveal estimates, using the actual model transaction.
/// Work duration uses effective power/rate; combined manual/auto timing is an
/// estimate because input scheduling and fractional tick ordering vary in play.
Map<String, Object?> simulateStage(
  GameCatalog catalog,
  int stage, {
  int samples = 50,
  double tapsPerSecond = 4,
  int tapLevel = 0,
  int autoLevel = 0,
  int rebirths = 0,
  Map<String, int> helpers = const {},
  Map<String, int> upgradeLevels = const {},
  bool reducedMotion = false,
}) {
  if (rebirths < 0 ||
      rebirths > PrestigeConfig.maxRebirths ||
      stage < 1 ||
      stage > StageConfig.maxStage ||
      samples < 1 ||
      samples > 10000 ||
      !tapsPerSecond.isFinite ||
      tapsPerSecond < 0 ||
      tapsPerSecond > 100 ||
      tapLevel < 0 ||
      tapLevel > 10 ||
      autoLevel < 0 ||
      autoLevel > 10) {
    throw const FormatException(
      'Invalid simulator inputs or zero progress rate.',
    );
  }
  final random = Random(20261204 + stage);
  var income = 0.0, work = 0.0, reveal = 0.0, durability = 0.0, openings = 0;
  final required = catalog.stages.at(stage).required;
  if (required * samples > 1000000 ||
      helpers.entries.any(
        (entry) =>
            HelperDefinition.find(entry.key) == null ||
            entry.value < 0 ||
            entry.value > HelperInventory.maxLevel,
      )) {
    throw const FormatException(
      'Limit simulation to one million openings and valid helper levels.',
    );
  }
  for (var trial = 0; trial < samples; trial++) {
    final game = PackGame(
      catalog: catalog,
      generator: CardGenerator(random: random),
    );
    final levels = <String, int>{...upgradeLevels};
    for (final entry in {
      'legacy_tap': tapLevel,
      'legacy_auto': autoLevel,
    }.entries) {
      if (catalog.upgrades.definitions.any((d) => d.id == entry.key)) {
        levels.putIfAbsent(entry.key, () => entry.value);
      }
    }
    game.loadFromJson({
      ...game.toJson(),
      'rebirth': {
        'count': rebirths,
        'coins': rebirths * catalog.prestige.coinBonus,
        'taps': rebirths * catalog.prestige.tapBonus,
        'special': (rebirths * catalog.prestige.specialChanceBonus).clamp(
          0,
          catalog.prestige.maxSpecialChanceBonus,
        ),
      },
      'stage': stage,
      'stageProgress': 0,
      'rewardedThroughStage': stage - 1,
      'stageContract': catalog.stages.at(stage).toJson(),
      'activePack': null,
      'tapStrengthLevel': tapLevel,
      'autoTapperLevel': autoLevel,
      'helpers': helpers,
      'upgradeState': {
        'schemaVersion': 1,
        'levels': levels,
        'elapsed': <String, double>{},
        'shops': catalog.upgrades.shops
            .map(
              (s) => {
                ...s.toJson(),
                'definitions': s.upgrades.map((d) => d.toJson()).toList(),
              },
            )
            .toList(),
      },
    });
    final initial = game.coins;
    for (var pack = 0; pack < required; pack++) {
      final points = game.tapsRequired;
      final seconds = game.secondsToOpen(tapsPerSecond);
      if (seconds == null) {
        throw const FormatException('No finite progress rate.');
      }
      work += seconds;
      game.upgrades.advance(seconds, game.helpers.autoSpeedBonus);
      durability += points;
      openings++;
      // Fast-forward only the simulation's unfinished progress. The model still
      // owns draws, helper rolls, discoveries, stage advancement and grants.
      final saved = game.toJson();
      (saved['activePack'] as Map<String, dynamic>)['progress'] = points - 1;
      game.loadFromJson(saved);
      game.tap();
      reveal += reducedMotion
          ? 0
          : OpeningSequence.duration(
                  game.lastRewards,
                  game.lastFirstDiscoveries,
                ).inMicroseconds /
                1000000;
      game.sellAll();
      game.finishOpening();
    }
    income += game.coins - initial;
  }
  final seconds = (work + reveal) / samples;
  return {
    'stage': stage,
    'world': catalog.worlds.at(stage).id,
    'worldDurability': catalog.worlds.at(stage).durability,
    'worldCoins': catalog.worlds.at(stage).coins,
    'samples': samples,
    'rebirths': rebirths,
    'packsRequired': required,
    'meanDurability': durability / openings,
    'workSeconds': work / samples,
    'openingSeconds': reveal / samples,
    'stageSeconds': seconds,
    'meanStageCoins': income / samples,
    'coinsPerSecond': seconds == 0 ? 0 : income / samples / seconds,
    'manualTapsPerSecond': tapsPerSecond,
    'tapLevel': tapLevel,
    'autoLevel': autoLevel,
    'helpers': helpers,
    'upgradeLevels': upgradeLevels,
    'seed': 20261204 + stage,
    'timing': 'shared upgrade calculations and attack intervals; evenly spaced manual taps',
    'rewards': 'actual model draws, helper rolls, milestone grants and sales',
  };
}

void main(List<String> args) {
  final values = <String, String>{};
  for (final arg in args) {
    final pair = arg.split('=');
    if (pair.length != 2 || !pair[0].startsWith('--')) {
      throw const FormatException('Use --name=value arguments.');
    }
    values[pair[0].substring(2)] = pair[1];
  }
  final path = values['catalog'];
  final catalog = path == null
      ? GameCatalog.starter()
      : GameCatalog.fromJson(
          jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>,
          Uri.parse(
            'https://bimbaptpquotgbrlooze.supabase.co/rest/v1/rpc/rr_catalog_v1',
          ),
        );
  final stages = (values['stages'] ?? '1,5,10,25,100')
      .split(',')
      .map(int.parse);
  final helpers = values.containsKey('helpers')
      ? Map<String, int>.from(jsonDecode(values['helpers']!) as Map)
      : <String, int>{};
  final reports = [
    for (final stage in stages)
      simulateStage(
        catalog,
        stage,
        samples: int.parse(values['samples'] ?? '50'),
        tapsPerSecond: double.parse(values['taps-per-second'] ?? '4'),
        tapLevel: int.parse(values['tap-level'] ?? '0'),
        autoLevel: int.parse(values['auto-level'] ?? '0'),
        rebirths: int.parse(values['rebirths'] ?? '0'),
        helpers: helpers,
        upgradeLevels: values.containsKey('upgrade-levels')
            ? Map<String, int>.from(
                jsonDecode(values['upgrade-levels']!) as Map,
              )
            : const {},
        reducedMotion: values['reduced-motion'] == 'true',
      ),
  ];
  print(
    const JsonEncoder.withIndent('  ').convert({
      'catalogVersion': catalog.version,
      'provisionalBalance': true,
      'reports': reports,
    }),
  );
}
