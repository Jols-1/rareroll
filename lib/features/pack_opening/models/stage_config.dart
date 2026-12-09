import 'dart:math' as math;

import 'pack_definition.dart';

/// Additive V1 progression contract. Curves are capped linear functions.
class StageConfig {
  StageConfig._(this._data);
  static const maxStage = 1000000;
  static const maxMoney = 9007199254740991;
  final Map<String, dynamic> _data;

  static Map<String, dynamic> defaults() => {
    'schemaVersion': 1,
    'ranges': [
      {
        'from': 1,
        'to': maxStage,
        'packs': {'base': 5, 'growth': 0, 'cap': 1000},
        'durability': {'base': 1, 'growth': .04, 'cap': 50},
        'rewards': {'base': 1, 'growth': .01, 'cap': 5},
      },
    ],
    'packUnlocks': {
      'beginner': 1,
      'basic': 3,
      'advanced': 6,
      'premium': 10,
      'legendary': 15,
    },
    'overrides': <Map<String, dynamic>>[],
    'milestones': [
      {'stage': 5, 'coins': 50},
      {'stage': 10, 'coins': 150},
      {'stage': 15, 'coins': 300},
    ],
  };

  factory StageConfig.fromJson(
    Object? raw,
    List<PackDefinition> packs,
    Set<String> cards,
  ) {
    final data = _object(raw);
    _keys(data, [
      'schemaVersion',
      'ranges',
      'packUnlocks',
      'overrides',
      'milestones',
    ]);
    if (data['schemaVersion'] != 1) {
      throw const FormatException('Unsupported stage contract.');
    }
    final ranges = _list(data['ranges'], 64);
    var next = 1;
    for (final range in ranges) {
      _keys(range, [
        'from',
        'to',
        'packs',
        'durability',
        'rewards',
        'eligiblePacks',
        'spawnWeights',
      ]);
      if (_integer(range['from'], 1, maxStage) != next) {
        throw const FormatException(
          'Stage ranges must be ordered and contiguous from 1.',
        );
      }
      final end = _integer(range['to'], next, maxStage);
      next = end + 1;
      for (final key in ['packs', 'durability', 'rewards']) {
        final curve = _object(range[key]);
        _keys(curve, ['base', 'growth', 'cap']);
        final cap = key == 'packs'
            ? 1000000.0
            : key == 'durability'
            ? 1000.0
            : 100.0;
        final base = _number(curve['base'], 1, cap);
        _number(curve['growth'], 0, cap);
        _number(curve['cap'], base, cap);
      }
    }
    if (next != maxStage + 1) {
      throw const FormatException(
        'Stage ranges must cover the supported stage limit.',
      );
    }
    final packIds = packs.map((p) => p.id).toSet();
    final unlocks = _object(data['packUnlocks'] ?? <String, dynamic>{});
    for (final entry in unlocks.entries) {
      if (!packIds.contains(entry.key)) {
        throw const FormatException('Unknown stage pack unlock.');
      }
      _integer(entry.value, 1, maxStage);
    }
    final overrides = _list(data['overrides'], 256, empty: true);
    final milestones = _list(data['milestones'], 256, empty: true);
    for (final list in [overrides, milestones]) {
      final seen = <int>{};
      for (final entry in list) {
        if (!seen.add(_integer(entry['stage'], 1, maxStage))) {
          throw const FormatException('Duplicate stage override or milestone.');
        }
      }
    }
    for (final override in overrides) {
      _keys(override, [
        'stage',
        'packsRequired',
        'durability',
        'rewards',
        'eligiblePacks',
        'spawnWeights',
      ]);
      if (override.containsKey('packsRequired')) {
        _integer(override['packsRequired'], 1, 1000000);
      }
      if (override.containsKey('durability')) {
        _number(override['durability'], 1, 1000);
      }
      if (override.containsKey('rewards')) _number(override['rewards'], 1, 100);
    }
    for (final entry in [...ranges, ...overrides]) {
      if (entry.containsKey('eligiblePacks')) {
        final pool = entry['eligiblePacks'];
        if (pool is! List ||
            pool.isEmpty ||
            pool.length > 100 ||
            pool.toSet().length != pool.length ||
            pool.any((id) => !packIds.contains(id))) {
          throw const FormatException('Invalid stage-specific pack pool.');
        }
      }
      if (entry.containsKey('spawnWeights')) {
        for (final weight in _object(entry['spawnWeights']).entries) {
          if (!packIds.contains(weight.key)) {
            throw const FormatException('Unknown stage pack weight.');
          }
          _number(weight.value, 0, 1000000);
        }
      }
    }
    for (final milestone in milestones) {
      _keys(milestone, ['stage', 'coins', 'cards']);
      _integer(milestone['coins'], 0, 1000000000);
      if (milestone.containsKey('cards')) {
        for (final entry in _object(milestone['cards']).entries) {
          if (!cards.contains(entry.key)) {
            throw const FormatException('Unknown milestone card.');
          }
          _integer(entry.value, 1, 100);
        }
      }
    }
    final config = StageConfig._(_freeze(data));
    // Pools change only at these boundaries. No million-stage iteration.
    final boundaries = <int>{1, maxStage};
    for (final range in ranges) {
      boundaries.add(range['from'] as int);
    }
    for (final value in unlocks.values) {
      boundaries.add(value as int);
    }
    for (final override in overrides) {
      final stage = override['stage'] as int;
      boundaries.add(stage);
      if (stage < maxStage) boundaries.add(stage + 1);
    }
    for (final stage in boundaries) {
      if (config.pool(packs, stage).isEmpty) {
        throw FormatException(
          'Stage $stage has no unlocked positive-weight spawn pool.',
        );
      }
    }
    return config;
  }

  factory StageConfig.fallback(List<PackDefinition> packs, Set<String> cards) {
    final data = defaults();
    (data['packUnlocks'] as Map).removeWhere(
      (id, _) => !packs.any((p) => p.id == id),
    );
    // Historical/custom catalogs keep a valid initial pool, even if Beginner is disabled.
    if (!packs.any(
      (p) =>
          p.spawnEnabled &&
          p.spawnWeight > 0 &&
          ((data['packUnlocks'] as Map)[p.id] ?? 1) == 1,
    )) {
      final first = packs.firstWhere(
        (p) => p.spawnEnabled && p.spawnWeight > 0,
      );
      (data['packUnlocks'] as Map)[first.id] = 1;
    }
    return StageConfig.fromJson(data, packs, cards);
  }

  Map<String, dynamic> toJson() => _copy(_data);
  static Map<String, dynamic> _copy(Map<String, dynamic> value) =>
      value.map((key, value) => MapEntry(key, _copyValue(value)));
  static Object? _copyValue(Object? value) => switch (value) {
    Map<String, dynamic>() => _copy(value),
    List() => value.map(_copyValue).toList(),
    _ => value,
  };
  static Map<String, dynamic> _freeze(Map<String, dynamic> value) =>
      Map.unmodifiable(
        value.map((key, value) => MapEntry(key, _freezeValue(value))),
      );
  static Object? _freezeValue(Object? value) => switch (value) {
    Map<String, dynamic>() => _freeze(value),
    List() => List.unmodifiable(value.map(_freezeValue)),
    _ => value,
  };

  StageValues at(int stage) {
    stage = stage.clamp(1, maxStage);
    final ranges = _list(_data['ranges'], 64);
    final range = ranges.firstWhere(
      (r) => stage >= (r['from'] as int) && stage <= (r['to'] as int),
    );
    final override = _list(
      _data['overrides'],
      256,
      empty: true,
    ).where((r) => r['stage'] == stage).firstOrNull;
    double curve(String key) {
      final c = _object(range[key]);
      return math.min(
        (c['cap'] as num).toDouble(),
        (c['base'] as num).toDouble() +
            (stage - (range['from'] as int)) * (c['growth'] as num),
      );
    }

    final milestone = _list(
      _data['milestones'],
      256,
      empty: true,
    ).where((m) => m['stage'] == stage).firstOrNull;
    return StageValues(
      stage: stage,
      required: (override?['packsRequired'] as int?) ?? curve('packs').ceil(),
      durability:
          (override?['durability'] as num?)?.toDouble() ?? curve('durability'),
      rewards: (override?['rewards'] as num?)?.toDouble() ?? curve('rewards'),
      coins: milestone?['coins'] as int? ?? 0,
      cards: Map.unmodifiable(
        _object(milestone?['cards'] ?? <String, dynamic>{})
            .map((id, count) => MapEntry(id, count as int)),
      ),
    );
  }

  List<({PackDefinition pack, double weight})> pool(
    List<PackDefinition> packs,
    int stage,
  ) {
    final range = _list(_data['ranges'], 64).firstWhere(
      (r) => stage >= (r['from'] as int) && stage <= (r['to'] as int),
    );
    final override = _list(
      _data['overrides'],
      256,
      empty: true,
    ).where((r) => r['stage'] == stage).firstOrNull;
    final eligible = override?['eligiblePacks'] ?? range['eligiblePacks'];
    final weights = {
      ..._object(range['spawnWeights'] ?? <String, dynamic>{}),
      ..._object(override?['spawnWeights'] ?? <String, dynamic>{}),
    };
    final unlocks = _object(_data['packUnlocks'] ?? <String, dynamic>{});
    return [
      for (final pack in packs)
        if (pack.spawnEnabled &&
            (unlocks[pack.id] as int? ?? 1) <= stage &&
            (eligible == null || (eligible as List).contains(pack.id)) &&
            (weights[pack.id] as num? ?? pack.spawnWeight) > 0)
          (
            pack: pack,
            weight: (weights[pack.id] as num? ?? pack.spawnWeight).toDouble(),
          ),
    ];
  }

  int? nextMilestone(int stage) {
    final values = _list(
      _data['milestones'],
      256,
      empty: true,
    ).map((m) => m['stage'] as int).where((n) => n >= stage).toList()..sort();
    return values.firstOrNull;
  }

  static void _keys(Map<String, dynamic> value, List<String> allowed) {
    if (value.keys.any((key) => !allowed.contains(key))) {
      throw const FormatException('Unknown stage configuration field.');
    }
  }

  static Map<String, dynamic> _object(Object? raw) {
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('Expected stage object.');
    }
    return raw;
  }

  static List<Map<String, dynamic>> _list(
    Object? raw,
    int limit, {
    bool empty = false,
  }) {
    if (raw is! List || raw.length > limit || (!empty && raw.isEmpty)) {
      throw const FormatException('Invalid stage list.');
    }
    return raw.map(_object).toList();
  }

  static int _integer(Object? raw, int min, int max) {
    if (raw is! int || raw < min || raw > max) {
      throw const FormatException('Invalid stage integer.');
    }
    return raw;
  }

  static double _number(Object? raw, double min, double max) {
    if (raw is! num || !raw.isFinite || raw < min || raw > max) {
      throw const FormatException('Invalid stage scaling value.');
    }
    return raw.toDouble();
  }
}

/// Frozen once per stage, including its one-time completion reward.
class StageValues {
  const StageValues({
    required this.stage,
    required this.required,
    required this.durability,
    required this.rewards,
    this.coins = 0,
    this.cards = const {},
  });
  final int stage, required, coins;
  final double durability, rewards;
  final Map<String, int> cards;
  Map<String, dynamic> toJson() => {
    'stage': stage,
    'required': required,
    'durability': durability,
    'rewards': rewards,
    'coins': coins,
    'cards': cards,
  };
  factory StageValues.fromJson(Map<String, dynamic> data, Set<String> cardIds) {
    final stage = StageConfig._integer(data['stage'], 1, StageConfig.maxStage);
    final required = StageConfig._integer(data['required'], 1, 1000000);
    final durability = StageConfig._number(data['durability'], 1, 1000);
    final rewards = StageConfig._number(data['rewards'], 1, 100);
    final coins = StageConfig._integer(data['coins'], 0, 1000000000);
    final cards = <String, int>{};
    for (final e in StageConfig._object(data['cards']).entries) {
      if (!cardIds.contains(e.key)) {
        throw const FormatException('Saved milestone card unavailable.');
      }
      cards[e.key] = StageConfig._integer(e.value, 1, 100);
    }
    return StageValues(
      stage: stage,
      required: required,
      durability: durability,
      rewards: rewards,
      coins: coins,
      cards: Map.unmodifiable(cards),
    );
  }
  PackDefinition scale(
    PackDefinition pack, {
    double worldDurability = 1,
    double worldCoins = 1,
  }) => PackDefinition(
    coinMultiplier: worldCoins,
    id: pack.id,
    name: pack.name,
    price: pack.price,
    minCards: (pack.minCards * rewards + 1e-9).floor().clamp(1, 100),
    maxCards: (pack.maxCards * rewards + 1e-9).floor().clamp(1, 100),
    tapsRequired: (pack.tapsRequired * durability * worldDurability)
        .ceil()
        .clamp(1, 1000000000),
    rarityHint: pack.rarityHint,
    available: pack.available,
    spawnEnabled: pack.spawnEnabled,
    configuredSpawnWeight: pack.configuredSpawnWeight,
    odds: pack.odds,
  );
}
