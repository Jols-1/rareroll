import 'dart:math' as math;
import 'dart:convert';

import 'stage_config.dart';

enum UpgradeEffect {
  tapFlat,
  tapPercent,
  criticalChance,
  criticalBonus,
  autoTapper,
  autoPercent,
}

/// One reusable offer. Percent powers use fractions (0.01 = one percent).
class UpgradeDefinition {
  UpgradeDefinition({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.maxLevel,
    required this.baseCost,
    required this.costGrowth,
    required this.powerPerLevel,
    this.intervalMs = 1000,
  });
  final String id, name, description;
  final UpgradeEffect type;
  final int maxLevel, baseCost, intervalMs;
  final double costGrowth, powerPerLevel;
  double effect(int level) => level * powerPerLevel;
  late final List<int> _costs = _buildCosts();
  List<int> _buildCosts() {
    var next = baseCost;
    return List.unmodifiable(
      List.generate(maxLevel, (_) {
        final current = next;
        next = current > StageConfig.maxMoney / costGrowth
            ? StageConfig.maxMoney + 1
            : (current * costGrowth).ceil();
        return current;
      }),
    );
  }

  int cost(int level) {
    if (level >= maxLevel) return 0;
    return _costs[level];
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'type': type.name,
    'maxLevel': maxLevel,
    'baseCost': baseCost,
    'costGrowth': costGrowth,
    'powerPerLevel': powerPerLevel,
    if (type == UpgradeEffect.autoTapper) 'intervalMs': intervalMs,
  };
  factory UpgradeDefinition.fromJson(Map<String, dynamic> data) {
    UpgradeCatalog.keys(data, [
      'id',
      'name',
      'description',
      'type',
      'maxLevel',
      'baseCost',
      'costGrowth',
      'powerPerLevel',
      'intervalMs',
    ]);
    final type = UpgradeEffect.values
        .where((v) => v.name == data['type'])
        .firstOrNull;
    if (type == null) {
      throw const FormatException('Unsupported upgrade effect.');
    }
    final definition = UpgradeDefinition(
      id: UpgradeCatalog.id(data['id']),
      name: UpgradeCatalog.text(data['name'], 80),
      description: UpgradeCatalog.text(data['description'], 300, empty: true),
      type: type,
      maxLevel: UpgradeCatalog.integer(data['maxLevel'], 1, 1000),
      baseCost: UpgradeCatalog.integer(data['baseCost'], 1, 1000000000),
      costGrowth: UpgradeCatalog.number(data['costGrowth'], 1, 10),
      powerPerLevel: UpgradeCatalog.number(
        data['powerPerLevel'],
        0.000001,
        1000000,
      ),
      intervalMs: type == UpgradeEffect.autoTapper
          ? UpgradeCatalog.integer(data['intervalMs'], 50, 60000)
          : 1000,
    );
    if (type != UpgradeEffect.autoTapper && data.containsKey('intervalMs')) {
      throw const FormatException('Intervals require an Auto Tapper.');
    }
    var total = 0;
    for (var i = 0; i < definition.maxLevel; i++) {
      final cost = definition.cost(i);
      if (cost > StageConfig.maxMoney - total) {
        throw const FormatException(
          'Maximum level is not numerically affordable.',
        );
      }
      total += cost;
    }
    return definition;
  }
  String effectLabel(int level) => switch (type) {
    UpgradeEffect.tapFlat => '+${_format(effect(level))} tap power',
    UpgradeEffect.tapPercent => '+${_format(effect(level) * 100)}% tap power',
    UpgradeEffect.criticalChance =>
      '${_format(math.min(1, effect(level)) * 100)}% Critical Coins chance',
    UpgradeEffect.criticalBonus =>
      '+${_format(effect(level) * 100)}% Critical Coins bonus',
    UpgradeEffect.autoPercent =>
      '+${_format(effect(level) * 100)}% auto damage',
    UpgradeEffect.autoTapper =>
      '${_format(effect(level))} damage / ${_format(intervalMs / 1000)}s',
  };
  static String _format(num value) =>
      value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
}

class UpgradeShop {
  const UpgradeShop({
    required this.id,
    required this.name,
    required this.description,
    required this.completionPercent,
    required this.upgrades,
  });
  final String id, name, description;
  final int completionPercent;
  final List<UpgradeDefinition> upgrades;
  int get requiredMaxed => (upgrades.length * completionPercent / 100).ceil();
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'completionPercent': completionPercent,
    'upgrades': upgrades.map((d) => d.id).toList(),
  };
}

/// Optional V1 catalog field. Locked shops use the current published order.
class UpgradeCatalog {
  const UpgradeCatalog._(this.completionPercent, this.shops);
  final int completionPercent;
  final List<UpgradeShop> shops;
  Iterable<UpgradeDefinition> get definitions =>
      shops.expand((s) => s.upgrades);
  factory UpgradeCatalog.fromJson(Object? raw) {
    final data = object(raw);
    keys(data, ['schemaVersion', 'completionPercent', 'shops', 'definitions']);
    if (data['schemaVersion'] != 1) {
      throw const FormatException('Unsupported upgrade schema.');
    }
    final percent = integer(data['completionPercent'], 1, 100);
    final definitions = <String, UpgradeDefinition>{};
    for (final row in rows(data['definitions'], 128)) {
      final definition = UpgradeDefinition.fromJson(row);
      if (definitions.containsKey(definition.id)) {
        throw const FormatException('Duplicate upgrade ID.');
      }
      definitions[definition.id] = definition;
    }
    final shops = <UpgradeShop>[];
    final used = <String>{};
    final shopIds = <String>{};
    for (final row in rows(data['shops'], 32)) {
      keys(row, ['id', 'name', 'description', 'completionPercent', 'upgrades']);
      final shopId = id(row['id']);
      if (!shopIds.add(shopId)) {
        throw const FormatException('Duplicate shop ID.');
      }
      final ids = row['upgrades'];
      if (ids is! List || ids.isEmpty || ids.length > 32) {
        throw const FormatException('A shop needs 1 to 32 upgrades.');
      }
      final offers = <UpgradeDefinition>[];
      for (final key in ids) {
        if (key is! String || !definitions.containsKey(key) || !used.add(key)) {
          throw const FormatException(
            'Each upgrade must belong to exactly one shop.',
          );
        }
        offers.add(definitions[key]!);
      }
      final shop = UpgradeShop(
        id: shopId,
        name: text(row['name'], 80),
        description: text(row['description'], 300, empty: true),
        completionPercent: integer(row['completionPercent'] ?? percent, 1, 100),
        upgrades: List.unmodifiable(offers),
      );
      // A finite, bounded cheapest path must exist before offering the next shop.
      final costs = offers.map((d) {
        var sum = 0;
        for (var i = 0; i < d.maxLevel; i++) {
          sum += d.cost(i);
        }
        return sum;
      }).toList()..sort();
      var unlockCost = 0;
      for (final cost in costs.take(shop.requiredMaxed)) {
        unlockCost += cost;
      }
      if (unlockCost > 1000000000000) {
        throw const FormatException(
          'Shop unlock path exceeds the provisional one-trillion-coin budget.',
        );
      }
      shops.add(shop);
    }
    if (used.length != definitions.length) {
      throw const FormatException('Every definition needs a shop.');
    }
    return UpgradeCatalog._(percent, List.unmodifiable(shops));
  }
  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'completionPercent': completionPercent,
    'shops': shops.map((s) => s.toJson()).toList(),
    'definitions': definitions.map((d) => d.toJson()).toList(),
  };
  factory UpgradeCatalog.defaults() => UpgradeCatalog.fromJson(defaultJson());
  static Map<String, dynamic> defaultJson() {
    Map<String, dynamic> d(
      String id,
      String name,
      String type,
      int max,
      int cost,
      double growth,
      double power, {
      int? interval,
    }) => {
      'id': id,
      'name': name,
      'description': switch (type) {
        'tapFlat' => 'Add manual progress per tap.',
        'tapPercent' => 'Additive bonus to total manual tap power.',
        'criticalChance' => 'Critical Coins chance on ordinary-card sales.',
        'criticalBonus' =>
          'Additional sale value when Critical Coins triggers.',
        'autoTapper' => 'Independent attacks; pauses during openings.',
        _ => 'Additive damage bonus for every owned Auto Tapper.',
      },
      'type': type,
      'maxLevel': max,
      'baseCost': cost,
      'costGrowth': growth,
      'powerPerLevel': power,
      'intervalMs': ?interval,
    };
    return {
      'schemaVersion': 1,
      'completionPercent': 70,
      'shops': [
        {
          'id': 'workshop',
          'name': 'The workshop',
          'description': 'Build your first set of tools.',
          'upgrades': [
            'legacy_tap',
            'legacy_auto',
            'workshop_tap_percent',
            'workshop_critical_chance',
            'workshop_critical_bonus',
            'workshop_auto_percent',
          ],
        },
        {
          'id': 'foundry',
          'name': 'The foundry',
          'description': 'Stronger tools. Another independent tapper.',
          'upgrades': [
            'foundry_tap',
            'foundry_auto',
            'foundry_tap_percent',
            'foundry_auto_percent',
          ],
        },
        {
          'id': 'laboratory',
          'name': 'The laboratory',
          'description': 'Refine the tools you already own.',
          'upgrades': [
            'laboratory_tap',
            'laboratory_auto',
            'laboratory_chance',
            'laboratory_bonus',
          ],
        },
      ],
      'definitions': [
        d('legacy_tap', 'Tap Strength', 'tapFlat', 10, 30, 2, 1),
        d(
          'legacy_auto',
          'Auto-Tapper',
          'autoTapper',
          10,
          200,
          2,
          .05,
          interval: 100,
        ),
        d(
          'workshop_tap_percent',
          'Precise grip',
          'tapPercent',
          20,
          50,
          1.25,
          .01,
        ),
        d(
          'workshop_critical_chance',
          'Lucky sale',
          'criticalChance',
          10,
          100,
          1.3,
          .01,
        ),
        d(
          'workshop_critical_bonus',
          'Bright bargain',
          'criticalBonus',
          10,
          120,
          1.3,
          .1,
        ),
        d(
          'workshop_auto_percent',
          'Weighted gears',
          'autoPercent',
          20,
          100,
          1.25,
          .02,
        ),
        d('foundry_tap', 'Forged grip', 'tapFlat', 20, 1000, 1.2, 2),
        d(
          'foundry_auto',
          'Foundry tapper',
          'autoTapper',
          20,
          2000,
          1.2,
          2,
          interval: 1000,
        ),
        d(
          'foundry_tap_percent',
          'Tempered grip',
          'tapPercent',
          20,
          1200,
          1.2,
          .02,
        ),
        d(
          'foundry_auto_percent',
          'Dense gears',
          'autoPercent',
          20,
          1500,
          1.2,
          .03,
        ),
        d('laboratory_tap', 'Calibrated grip', 'tapFlat', 30, 10000, 1.15, 5),
        d(
          'laboratory_auto',
          'Laboratory tapper',
          'autoTapper',
          30,
          15000,
          1.15,
          5,
          interval: 750,
        ),
        d(
          'laboratory_chance',
          'Measured luck',
          'criticalChance',
          20,
          10000,
          1.15,
          .01,
        ),
        d(
          'laboratory_bonus',
          'Perfect bargain',
          'criticalBonus',
          20,
          12000,
          1.15,
          .1,
        ),
      ],
    };
  }

  static Map<String, dynamic> object(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected upgrade object.');
    }
    return value;
  }

  static List<Map<String, dynamic>> rows(Object? value, int max) {
    if (value is! List || value.isEmpty || value.length > max) {
      throw const FormatException('Invalid upgrade list.');
    }
    return value.map(object).toList();
  }

  static void keys(Map<String, dynamic> value, List<String> allowed) {
    if (value.keys.any((k) => !allowed.contains(k))) {
      throw const FormatException('Unknown upgrade field.');
    }
  }

  static int integer(Object? value, int min, int max) {
    if (value is! int || value < min || value > max) {
      throw const FormatException('Invalid upgrade integer.');
    }
    return value;
  }

  static double number(Object? value, double min, double max) {
    if (value is! num || !value.isFinite || value < min || value > max) {
      throw const FormatException('Invalid upgrade number.');
    }
    return value.toDouble();
  }

  static String id(Object? value) {
    if (value is! String ||
        !RegExp(r'^[a-z][a-z0-9_]{0,63}$').hasMatch(value)) {
      throw const FormatException('Invalid stable upgrade ID.');
    }
    return value;
  }

  static String text(Object? value, int max, {bool empty = false}) {
    if (value is! String ||
        utf8.encode(value).length > max ||
        (!empty && value.trim().isEmpty) ||
        RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f]').hasMatch(value)) {
      throw const FormatException('Invalid upgrade text.');
    }
    return value;
  }
}
