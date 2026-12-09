import 'dart:typed_data';

import 'pack_definition.dart';
import 'stage_config.dart';
import 'upgrade_catalog.dart';

class WorldDefinition {
  const WorldDefinition({
    required this.id,
    required this.name,
    required this.description,
    required this.startStage,
    required this.eligiblePacks,
    this.spawnWeights = const {},
    this.background,
    this.durability = 1,
    this.coins = 1,
    this.imageBytes,
    this.imageUri,
  });
  final String id, name, description;
  final int startStage;
  final List<String> eligiblePacks;
  final Map<String, double> spawnWeights;
  final String? background;
  final double durability, coins;
  final Uri? imageUri;
  final Uint8List? imageBytes;
  String? get assetPath => background?.startsWith('/assets/') == true
      ? 'assets/cards/${background!.substring(8)}'
      : null;
  WorldDefinition withImage(Uri? uri, Uint8List? bytes) => WorldDefinition(
    id: id,
    name: name,
    description: description,
    startStage: startStage,
    eligiblePacks: eligiblePacks,
    spawnWeights: spawnWeights,
    background: background,
    durability: durability,
    coins: coins,
    imageUri: uri,
    imageBytes: bytes,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'startStage': startStage,
    'eligiblePacks': eligiblePacks,
    'spawnWeights': spawnWeights,
    'background': background,
    'durability': durability,
    'coins': coins,
  };
}

/// Optional V1 worlds, selected from continuous global stages. No travel state.
class WorldConfig {
  WorldConfig(this.worlds);
  final List<WorldDefinition> worlds;
  static final idPattern = RegExp(r'^[a-z][a-z0-9_]{0,63}$');
  static Map<String, dynamic> defaults(List<PackDefinition> packs) => {
    'schemaVersion': 1,
    'worlds': [
      for (final row in [
        ('workshop', 'Workshop', 1),
        ('enchanted_forest', 'Enchanted Forest', 25),
        ('crystal_cavern', 'Crystal Cavern', 50),
      ])
        {
          'id': row.$1,
          'name': row.$2,
          'description': 'Continue discovering packs.',
          'startStage': row.$3,
          'eligiblePacks': packs.map((p) => p.id).toList(),
          'spawnWeights': <String, double>{},
          'background': null,
          'durability': 1,
          'coins': 1,
        },
    ],
  };
  WorldDefinition at(int stage) =>
      worlds.lastWhere((w) => w.startStage <= stage);
  WorldDefinition? next(int stage) =>
      worlds.where((w) => w.startStage > stage).firstOrNull;
  List<({PackDefinition pack, double weight})> pool(
    List<PackDefinition> packs,
    StageConfig stages,
    int stage,
  ) {
    final world = at(stage);
    return [
      for (final entry in stages.pool(packs, stage))
        if (world.eligiblePacks.contains(entry.pack.id) &&
            (world.spawnWeights[entry.pack.id] ?? entry.weight) > 0)
          (
            pack: entry.pack,
            weight: world.spawnWeights[entry.pack.id] ?? entry.weight,
          ),
    ];
  }

  factory WorldConfig.fromJson(
    Object? raw,
    List<PackDefinition> packs,
    StageConfig stages,
    Uri endpoint,
  ) {
    final d = UpgradeCatalog.object(raw);
    UpgradeCatalog.keys(d, ['schemaVersion', 'worlds']);
    if (d['schemaVersion'] != 1 ||
        d['worlds'] is! List ||
        (d['worlds'] as List).isEmpty ||
        (d['worlds'] as List).length > 64) {
      throw const FormatException('Invalid world schema.');
    }
    final ids = <String>{}, packIds = packs.map((p) => p.id).toSet();
    var prior = 0;
    final result = <WorldDefinition>[];
    for (final rawWorld in d['worlds'] as List) {
      final v = UpgradeCatalog.object(rawWorld);
      UpgradeCatalog.keys(v, [
        'id',
        'name',
        'description',
        'startStage',
        'eligiblePacks',
        'spawnWeights',
        'background',
        'durability',
        'coins',
      ]);
      final id = v['id'], name = v['name'], description = v['description'];
      if (id is! String ||
          !idPattern.hasMatch(id) ||
          !ids.add(id) ||
          name is! String ||
          name.trim().isEmpty ||
          name.length > 80 ||
          description is! String ||
          description.length > 1000) {
        throw const FormatException('Invalid world identity.');
      }
      final start = UpgradeCatalog.integer(
        v['startStage'],
        1,
        StageConfig.maxStage,
      );
      if ((prior == 0 && start != 1) || start <= prior) {
        throw const FormatException('World stages must increase from 1.');
      }
      prior = start;
      final pool = v['eligiblePacks'];
      if (pool is! List ||
          pool.isEmpty ||
          pool.length > 100 ||
          pool.toSet().length != pool.length ||
          pool.any((id) => !packIds.contains(id))) {
        throw const FormatException('Invalid world pack pool.');
      }
      final weights = UpgradeCatalog.object(v['spawnWeights']);
      if (weights.keys.any((id) => !pool.contains(id))) {
        throw const FormatException('Unknown world weight.');
      }
      if (!v.containsKey('background')) {
        throw const FormatException('Missing world background field.');
      }
      final art = v['background'];
      if (art != null &&
          (art is! String ||
              !RegExp(
                r'^(/assets/(sprout|moon|ember|grove|compass|crown|sun)\.svg|/art\.php\?id=[a-f0-9]{32}\.(png|jpg|webp))$',
              ).hasMatch(art))) {
        throw const FormatException('Invalid world background.');
      }
      result.add(
        WorldDefinition(
          id: id,
          name: name,
          description: description,
          startStage: start,
          eligiblePacks: List.unmodifiable(pool.cast<String>()),
          spawnWeights: Map.unmodifiable(
            weights.map(
              (k, v) => MapEntry(k, UpgradeCatalog.number(v, 0, 1000000)),
            ),
          ),
          background: art as String?,
          durability: UpgradeCatalog.number(v['durability'], .1, 100),
          coins: UpgradeCatalog.number(v['coins'], .1, 100),
          imageUri: art is String && art.startsWith('/art.php?')
              ? endpoint.resolve(art)
              : null,
        ),
      );
    }
    final config = WorldConfig(List.unmodifiable(result));
    final stageData = stages.toJson();
    final boundaries = <int>{
      1,
      StageConfig.maxStage,
      ...result.map((w) => w.startStage),
    };
    for (final row in stageData['ranges'] as List) {
      boundaries.add(row['from'] as int);
    }
    for (final row in stageData['overrides'] as List) {
      final n = row['stage'] as int;
      boundaries.add(n);
      if (n < StageConfig.maxStage) boundaries.add(n + 1);
    }
    for (final n in (stageData['packUnlocks'] as Map).values) {
      boundaries.add(n as int);
    }
    for (final n in boundaries) {
      if (config.pool(packs, stages, n).isEmpty) {
        throw FormatException('World at Stage $n has no eligible free pack.');
      }
    }
    return config;
  }
  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'worlds': worlds.map((w) => w.toJson()).toList(),
  };
}
