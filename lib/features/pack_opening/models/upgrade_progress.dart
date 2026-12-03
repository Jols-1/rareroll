import 'dart:math' as math;

import 'stage_config.dart';
import 'upgrade_catalog.dart';

class UpgradeQuote {
  const UpgradeQuote({
    required this.definition,
    required this.fromLevel,
    required this.quantity,
    required this.cost,
    required this.affordable,
  });
  final UpgradeDefinition definition;
  final int fromLevel, quantity, cost;
  final bool affordable;
  int get toLevel => fromLevel + quantity;
  bool get maxed => fromLevel >= definition.maxLevel;
}

/// Durable unlocked offers. Catalog updates never rewrite an acquired contract.
class UpgradeProgress {
  UpgradeProgress(this.catalog) : _shops = [catalog.shops.first];
  final UpgradeCatalog catalog;
  final List<UpgradeShop> _shops;
  final Map<String, int> _levels = {};
  final Map<String, double> _elapsed = {};
  List<UpgradeShop> get shops => List.unmodifiable(_shops);
  List<UpgradeShop> get lockedShops =>
      catalog.shops.where((s) => !_shops.any((p) => p.id == s.id)).toList();
  Iterable<UpgradeDefinition> get offers => _shops.expand((s) => s.upgrades);
  void _validateFutureOwnership() {
    if (_shops.length + lockedShops.length > 128) {
      throw const FormatException('Saved shop capacity exceeded.');
    }
    for (final shop in lockedShops) {
      if (shop.upgrades.any((d) => definition(d.id) != null)) {
        throw const FormatException('Upgrade identity moved between shops.');
      }
    }
  }

  int level(String id) => _levels[id] ?? 0;
  UpgradeDefinition? definition(String id) =>
      offers.where((d) => d.id == id).firstOrNull;
  double effect(UpgradeEffect type) => offers
      .where((d) => d.type == type)
      .fold(0, (v, d) => v + d.effect(level(d.id)));
  int maxedIn(UpgradeShop shop) =>
      shop.upgrades.where((d) => level(d.id) >= d.maxLevel).length;
  UpgradeQuote? quote(String id, int quantity, int coins) {
    if (![0, 1, 10, 100].contains(quantity)) return null;
    final d = definition(id);
    if (d == null) return null;
    final from = level(id);
    final limit = quantity == 0
        ? d.maxLevel - from
        : math.min(quantity, d.maxLevel - from);
    var count = 0, total = 0;
    while (count < limit) {
      final cost = d.cost(from + count);
      if (cost > StageConfig.maxMoney - total) break;
      if (quantity == 0 && cost > coins - total) break;
      total += cost;
      count++;
    }
    return UpgradeQuote(
      definition: d,
      fromLevel: from,
      quantity: count,
      cost: total,
      affordable:
          count > 0 && (quantity == 0 || count == limit) && total <= coins,
    );
  }

  bool purchase(UpgradeQuote quote, {int? expectedLevel}) {
    final current = level(quote.definition.id);
    if (!quote.affordable ||
        current != quote.fromLevel ||
        !identical(definition(quote.definition.id), quote.definition) ||
        quote.quantity < 1 ||
        quote.toLevel > quote.definition.maxLevel ||
        (expectedLevel != null && current != expectedLevel)) {
      return false;
    }
    var cost = 0;
    for (var i = current; i < quote.toLevel; i++) {
      cost += quote.definition.cost(i);
    }
    if (cost != quote.cost) return false;
    _levels[quote.definition.id] = quote.toLevel;
    unlockAvailable();
    return true;
  }

  void unlockAvailable() {
    while (lockedShops.isNotEmpty &&
        maxedIn(_shops.last) >= _shops.last.requiredMaxed) {
      if (_shops.length >= 128) {
        throw const FormatException('Saved shop capacity exceeded.');
      }
      final next = lockedShops.first;
      if (next.upgrades.any((d) => definition(d.id) != null)) {
        throw const FormatException('Upgrade identity moved between shops.');
      }
      _shops.add(next);
    }
  }

  double get autoDamagePerSecond => offers
      .where((d) => d.type == UpgradeEffect.autoTapper)
      .fold(
        0,
        (v, d) => v + (d.powerPerLevel * 1000 / d.intervalMs) * level(d.id),
      );
  double advance(double seconds, double speedBonus) {
    var damage = 0.0;
    for (final d in offers.where(
      (d) => d.type == UpgradeEffect.autoTapper && level(d.id) > 0,
    )) {
      final interval = d.intervalMs / 1000 / (1 + speedBonus);
      final elapsed = (_elapsed[d.id] ?? 0) + seconds;
      final attacks = _attackCount(d, seconds, speedBonus);
      _elapsed[d.id] = (elapsed - attacks * interval).clamp(0, interval);
      damage += attacks * d.effect(level(d.id));
    }
    return damage;
  }

  double damageOver(double seconds, double speedBonus) {
    return offers
        .where((d) => d.type == UpgradeEffect.autoTapper && level(d.id) > 0)
        .fold(0, (damage, d) {
          final attacks = _attackCount(d, seconds, speedBonus);
          return damage + attacks * d.effect(level(d.id));
        });
  }

  int _attackCount(UpgradeDefinition d, double seconds, double speedBonus) =>
      (((_elapsed[d.id] ?? 0) + seconds + 1e-10) /
              (d.intervalMs / 1000 / (1 + speedBonus)))
          .floor();
  void importLegacy(int tap, int auto) {
    for (final e in {'legacy_tap': tap, 'legacy_auto': auto}.entries) {
      final d = definition(e.key);
      if (d != null && e.value > level(e.key)) {
        if (e.value > d.maxLevel) {
          throw const FormatException('Legacy upgrade limit unavailable.');
        }
        _levels[e.key] = e.value;
      }
    }
    unlockAvailable();
  }

  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'levels': Map<String, int>.from(_levels),
    'elapsed': Map<String, double>.from(_elapsed),
    'shops': _shops
        .map(
          (s) => {
            ...s.toJson(),
            'definitions': s.upgrades.map((d) => d.toJson()).toList(),
          },
        )
        .toList(),
  };
  factory UpgradeProgress.restore(
    UpgradeCatalog catalog,
    Object? raw, {
    required int tap,
    required int auto,
  }) {
    if (raw == null) {
      final result = UpgradeProgress(UpgradeCatalog.defaults());
      result.importLegacy(tap, auto);
      return UpgradeProgress._withCatalog(catalog, result);
    }
    final data = UpgradeCatalog.object(raw);
    UpgradeCatalog.keys(data, ['schemaVersion', 'levels', 'elapsed', 'shops']);
    if (data['schemaVersion'] != 1) {
      throw const FormatException('Unsupported saved upgrade state.');
    }
    final result = UpgradeProgress(catalog).._shops.clear();
    final seen = <String>{};
    for (final row in UpgradeCatalog.rows(data['shops'], 128)) {
      final copy = {...row};
      final definitions = copy.remove('definitions');
      final frozen = UpgradeCatalog.fromJson({
        'schemaVersion': 1,
        'completionPercent': copy['completionPercent'],
        'shops': [copy],
        'definitions': definitions,
      });
      if (result._shops.any((s) => s.id == frozen.shops.single.id) ||
          frozen.definitions.any((d) => !seen.add(d.id))) {
        throw const FormatException('Duplicate saved shop identity.');
      }
      result._shops.add(frozen.shops.single);
    }
    for (final e in UpgradeCatalog.object(data['levels']).entries) {
      final d = result.definition(e.key);
      if (d == null) {
        throw const FormatException('Purchased upgrade contract missing.');
      }
      result._levels[e.key] = UpgradeCatalog.integer(e.value, 0, d.maxLevel);
    }
    for (final e in UpgradeCatalog.object(data['elapsed']).entries) {
      final d = result.definition(e.key);
      if (d == null || d.type != UpgradeEffect.autoTapper) {
        throw const FormatException('Invalid saved tapper clock.');
      }
      result._elapsed[e.key] = UpgradeCatalog.number(
        e.value,
        0,
        d.intervalMs / 1000,
      );
    }
    result._validateFutureOwnership();
    result.importLegacy(tap, auto);
    return result;
  }
  factory UpgradeProgress._withCatalog(
    UpgradeCatalog catalog,
    UpgradeProgress source,
  ) {
    final result = UpgradeProgress(catalog).._shops.clear();
    result._shops.addAll(source._shops);
    result._levels.addAll(source._levels);
    result._validateFutureOwnership();
    result.unlockAvailable();
    return result;
  }
}
