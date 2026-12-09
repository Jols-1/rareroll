import 'dart:collection';
import 'dart:math';

import '../services/card_generator.dart';
import 'card_definition.dart';
import 'helper_definition.dart';
import 'pack_definition.dart';
import 'game_catalog.dart';
import 'stage_config.dart';
import 'upgrade_catalog.dart';
import 'upgrade_progress.dart';
import 'prestige_config.dart';
import 'world_config.dart';

/// Pure Dart gameplay rules, independent of widgets and animation timing.
class PackGame {
  PackGame({CardGenerator? generator, GameCatalog? catalog})
    : _generator = generator ?? CardGenerator(),
      catalog = catalog ?? GameCatalog.starter() {
    _coins = this.catalog.startingCoins;
    ensurePack();
  }

  final CardGenerator _generator;
  final GameCatalog catalog;
  RebirthProgress rebirths = const RebirthProgress();
  int _worldStage = 1;
  final Set<String> _worldDiscoveries = {};
  WorldDefinition get currentWorld => catalog.worlds.at(_worldStage);
  WorldDefinition? get nextWorld => catalog.worlds.next(_worldStage);
  Set<String> get worldDiscoveries => Set.unmodifiable(_worldDiscoveries);
  void _enterWorld() {
    _worldStage = _stage;
    _worldDiscoveries.addAll(
      catalog.worlds.worlds
          .where((w) => w.startStage <= _stage)
          .map((w) => w.id),
    );
  }

  int get rebirthRequirement => catalog.prestige.requiredStage(rebirths.count);
  bool get canRebirth =>
      !_resolving &&
      !_openingPending &&
      stage >= rebirthRequirement &&
      rebirths.count < PrestigeConfig.maxRebirths;
  int _coins = PackCatalog.startingCoins;
  late UpgradeProgress upgrades = UpgradeProgress(catalog.upgrades);
  int get _tapStrengthLevel => upgrades.level('legacy_tap');
  static const maxTapStrengthLevel = 10;
  int get tapStrengthLevel => _tapStrengthLevel;
  int get tapStrength =>
      (1 + upgrades.effect(UpgradeEffect.tapFlat)).floor().clamp(1, 1000000000);

  /// Effective manual tap power with helper bonus.
  int get effectiveTapPower => _tapPowerAt(_tapStrengthLevel);
  int _tapPowerAt(int level) {
    final d = upgrades.definition('legacy_tap');
    final flat =
        1 +
        upgrades.effect(UpgradeEffect.tapFlat) +
        (d == null ? 0 : d.effect(level) - d.effect(_tapStrengthLevel));
    return (flat *
            (1 +
                upgrades.effect(UpgradeEffect.tapPercent) +
                _helpers.manualTapBonus +
                rebirths.taps))
        .floor()
        .clamp(1, 1000000000);
  }

  int get nextEffectiveTapPower =>
      _tapPowerAt(min(_tapStrengthLevel + 1, tapLevelLimit));
  int get tapLevelLimit =>
      upgrades.definition('legacy_tap')?.maxLevel ?? maxTapStrengthLevel;
  int get tapUpgradeCost =>
      upgrades.definition('legacy_tap')?.cost(_tapStrengthLevel) ??
      StageConfig.maxMoney;
  bool get upgradeWouldStrandPlayer => false;
  bool get canUpgradeTap =>
      !_resolving &&
      upgrades.definition('legacy_tap') != null &&
      _tapStrengthLevel < tapLevelLimit &&
      _coins >= tapUpgradeCost &&
      !upgradeWouldStrandPlayer;

  bool buyTapUpgrade() {
    return buyUpgrade('legacy_tap', 1);
  }

  UpgradeQuote? upgradeQuote(String id, int quantity) =>
      upgrades.quote(id, quantity, _coins);
  bool buyUpgrade(String id, int quantity, {int? expectedLevel}) {
    if (_resolving) return false;
    final quote = upgradeQuote(id, quantity);
    if (quote == null ||
        !upgrades.purchase(quote, expectedLevel: expectedLevel)) {
      return false;
    }
    _coins -= quote.cost;
    return true;
  }

  // Convenience unlocks are separate from the explicit on/off switches.
  static const autoSellCost = 500;
  static const autoBuyCost = 1000;
  bool _autoSellUnlocked = false;
  bool _autoSellEnabled = false;
  bool _autoBuyUnlocked = false;
  bool _autoBuyEnabled = false;
  String _autoBuyPackId = 'beginner';
  bool _reducedMotion = false;
  static const defaultMusicVolume = .35;
  static const defaultEffectsVolume = .65;
  double musicVolume = defaultMusicVolume;
  double effectsVolume = defaultEffectsVolume;

  static double _readVolume(Object? value, double fallback) =>
      value is num && value.isFinite
      ? value.clamp(0.0, 1.0).toDouble()
      : fallback;
  bool _vibrationEnabled = false;
  int _lastAutoSale = 0;
  bool get autoSellUnlocked => _autoSellUnlocked;
  bool get autoSellEnabled => _autoSellEnabled;
  bool get autoBuyUnlocked => _autoBuyUnlocked;
  bool get autoBuyEnabled => _autoBuyEnabled;
  String get autoBuyPackId => _autoBuyPackId;
  PackDefinition? get autoBuyPack => catalog.pack(_autoBuyPackId);
  bool get reducedMotion => _reducedMotion;
  bool get vibrationEnabled => _vibrationEnabled;
  bool setVibrationEnabled(bool enabled) {
    if (enabled == _vibrationEnabled) return false;
    _vibrationEnabled = enabled;
    return true;
  }

  int get lastAutoSale => _lastAutoSale;
  bool _canSpendOnUpgrade(int cost) => !_resolving && _coins >= cost;
  bool get canUnlockAutoSell =>
      !_autoSellUnlocked && _canSpendOnUpgrade(autoSellCost);
  bool get canUnlockAutoBuy => false;

  bool unlockAutoSell() {
    if (!canUnlockAutoSell) return false;
    _coins -= autoSellCost;
    _autoSellUnlocked = true;
    return true;
  }

  bool unlockAutoBuy() => false;

  bool setAutoSellEnabled(bool enabled) {
    if (_resolving || !_autoSellUnlocked || enabled == _autoSellEnabled) {
      return false;
    }
    _autoSellEnabled = enabled;
    return true;
  }

  bool setAutoBuyEnabled(bool enabled) => false;
  bool selectAutoBuyPack(String id) => false;

  bool setReducedMotion(bool enabled) {
    if (enabled == _reducedMotion) return false;
    _reducedMotion = enabled;
    return true;
  }

  // ── Auto-tapper ──

  int get _autoTapperLevel => upgrades.level('legacy_auto');
  static const maxAutoTapperLevel = 10;
  int get autoTapperLevel => _autoTapperLevel;

  /// +0.5 progress per second per level, boosted by Clockwork Owl helper.
  double get autoProgressPerSecond => _autoProgressAt(_autoTapperLevel);
  double _autoProgressAt(int level) {
    final base = upgrades.offers
        .where((d) => d.type == UpgradeEffect.autoTapper)
        .fold(
          0.0,
          (sum, d) =>
              sum +
              (d.powerPerLevel * 1000 / d.intervalMs) *
                  (d.id == 'legacy_auto' ? level : upgrades.level(d.id)),
        );
    return base *
        (1 + _helpers.autoSpeedBonus) *
        (1 + upgrades.effect(UpgradeEffect.autoPercent));
  }

  double get nextAutoProgressPerSecond =>
      _autoProgressAt(min(_autoTapperLevel + 1, autoLevelLimit));
  int get autoLevelLimit =>
      upgrades.definition('legacy_auto')?.maxLevel ?? maxAutoTapperLevel;
  int get autoTapperCost =>
      upgrades.definition('legacy_auto')?.cost(_autoTapperLevel) ??
      StageConfig.maxMoney;
  bool get autoTapperMaxed => _autoTapperLevel >= autoLevelLimit;
  bool get canBuyAutoTapper =>
      upgrades.definition('legacy_auto') != null &&
      !autoTapperMaxed &&
      _canSpendOnUpgrade(autoTapperCost);

  bool buyAutoTapper() {
    return buyUpgrade('legacy_auto', 1);
  }

  /// Fractional progress accumulator for sub-integer auto-tap increments.
  double _autoProgress = 0;

  /// Apply elapsed-time auto-tapper progress. Returns true if game state changed.
  bool applyAutoTap(double deltaSeconds) {
    // Discard background gaps and invalid deltas: no offline catch-up or unbounded loop.
    if (_resolving ||
        !deltaSeconds.isFinite ||
        deltaSeconds <= 0 ||
        deltaSeconds > 1) {
      return false;
    }
    if (autoProgressPerSecond == 0 || !canTap) {
      return false;
    }
    _autoProgress +=
        upgrades.advance(deltaSeconds, _helpers.autoSpeedBonus) *
        (1 + upgrades.effect(UpgradeEffect.autoPercent));
    if (_autoProgress + 1e-9 < 1) return false;
    final wholeTaps = (_autoProgress + 1e-9).floor().clamp(0, 1000000000);
    _autoProgress = (_autoProgress - wholeTaps).clamp(0, 1);
    return _applyProgress(wholeTaps);
  }

  // ── Helpers ──

  final HelperInventory _helpers = HelperInventory();
  HelperInventory get helpers => _helpers;
  HelperDefinition? _lastHelper;
  HelperDefinition? get lastHelper => _lastHelper;

  /// Special Cards live exclusively in _helpers, never the saleable inventory.
  bool isSpecialCard(String id) => HelperDefinition.find(id) != null;

  /// Helper drop chances per pack tier (independent bonus roll).
  static const _helperChances = <String, double>{
    'beginner': 0,
    'basic': 0.002,
    'advanced': 0.005,
    'premium': 0.01,
    'legendary': 0.02,
  };

  double specialCardDropChance(String packId) =>
      ((_helperChances[packId] ?? 0) + rebirths.special).clamp(0, 1);

  /// Roll for a helper card bonus. Returns the awarded helper or null.
  HelperDefinition? _rollHelper(PackDefinition pack) {
    final chance = specialCardDropChance(pack.id);
    if (chance <= 0) return null;
    if (_generator.random.nextDouble() >= chance) return null;
    // Pick a random helper that isn't maxed
    final eligible = HelperDefinition.all
        .where((h) => !_helpers.isMaxed(h.id))
        .toList();
    if (eligible.isEmpty) return null;
    final helper = eligible[_generator.random.nextInt(eligible.length)];
    _helpers.award(helper.id);
    return helper;
  }

  PackDefinition? _activePack;
  PackDefinition? _lastPurchasedPack;
  PackDefinition? _lastOpenedPack;
  final Map<String, int> _storedPacks = {};
  Queue<_PackBatch>? _purchaseQueue;
  // Preserve stacks already owned by a running session when this change reloads.
  // Older stacks had no purchase sequence, so retain their tier insertion order.
  Queue<_PackBatch> get _queue => _purchaseQueue ??= Queue.of(
    _storedPacks.entries.map((entry) => _PackBatch(entry.key, entry.value)),
  );
  final Map<String, int> _ownedCards = {};
  bool _resolving = false;
  bool _openingPending = false;
  bool get openingPending => _openingPending;
  int _stage = 1, _stageProgress = 0, _rewardedThrough = 0;
  StageValues? _stageContract;
  int? _lastCompletedStage;
  int _lastMilestoneCoins = 0;
  int get stage => _stage;
  int get stageProgress => _stageProgress;
  StageValues get stageValues => _stageContract ??= catalog.stages.at(_stage);
  int get stageRequired => stageValues.required;
  int? get nextMilestone => catalog.stages.nextMilestone(
    _rewardedThrough >= _stage ? _stage + 1 : _stage,
  );
  int? get lastCompletedStage => _lastCompletedStage;
  int get lastMilestoneCoins => _lastMilestoneCoins;
  static int _add(int current, int amount) =>
      amount > StageConfig.maxMoney - current
      ? StageConfig.maxMoney
      : current + amount;
  void _credit(int amount) {
    _coins = _add(_coins, amount);
  }

  void _awardCard(String id, int amount) {
    _ownedCards[id] = _add(_ownedCards[id] ?? 0, amount);
    _discovered.add(id);
  }

  void _completeStagePack() {
    _lastCompletedStage = null;
    _lastMilestoneCoins = 0;
    if (++_stageProgress < stageRequired) return;
    if (_stage == StageConfig.maxStage && _rewardedThrough >= _stage) {
      _stageProgress = 0;
      return;
    }
    _lastCompletedStage = _stage;
    if (_stage > _rewardedThrough) {
      _lastMilestoneCoins =
          (stageValues.coins * currentWorld.coins * (1 + rebirths.coins))
              .floor()
              .clamp(0, StageConfig.maxMoney);
      _credit(_lastMilestoneCoins);
      for (final reward in stageValues.cards.entries) {
        _awardCard(reward.key, reward.value);
      }
      _rewardedThrough = _stage;
    }
    _stageProgress = 0;
    if (_stage < StageConfig.maxStage) _stage++;
    _stageContract = catalog.stages.at(_stage);
  }

  int _progress = 0;
  int _packsOpened = 0;
  List<CardDefinition> _lastRewards = const [];
  List<bool> _lastFirstDiscoveries = const [];
  final Set<String> _discovered = {};

  int get coins => _coins;
  PackDefinition? get activePack {
    return _activePack;
  }

  PackDefinition? get nextPack {
    return _queue.isEmpty ? null : catalog.pack(_queue.first.packId);
  }

  int get packTotal => storedPackTotal + (_activePack == null ? 0 : 1);
  int packCount(String packId) =>
      storedPackCount(packId) + (_activePack?.id == packId ? 1 : 0);
  PackDefinition? get lastPurchasedPack => _lastPurchasedPack;
  PackDefinition? get lastOpenedPack => _lastOpenedPack;
  Map<String, int> get storedPacks => Map.unmodifiable(_storedPacks);
  int storedPackCount(String packId) => _storedPacks[packId] ?? 0;
  int get storedPackTotal =>
      _storedPacks.values.fold(0, (sum, count) => sum + count);
  Map<String, int> get ownedCards => Map.unmodifiable(_ownedCards);
  int ownedCount(String id) => _ownedCards[id] ?? 0;
  int get ownedCardTotal =>
      _ownedCards.values.fold(0, (sum, count) => _add(sum, count));
  bool isDiscovered(String id) => _discovered.contains(id);
  int get discoveredCount => _discovered.length;
  int get progress => _progress;
  int get packsOpened => _packsOpened;
  CardDefinition? get lastCard => _lastRewards.firstOrNull;
  List<CardDefinition> get lastRewards => _lastRewards;
  List<bool> get lastFirstDiscoveries => _lastFirstDiscoveries;
  Set<String> get discovered => Set.unmodifiable(_discovered);

  /// Effective required progress with Pack Whisperer reduction.
  int get effectiveRequiredProgress {
    final base = activePack?.tapsRequired ?? 0;
    if (base == 0) return 0;
    return max(1, (base * (1 - _helpers.progressReduction)).ceil());
  }

  int get tapsRequired => effectiveRequiredProgress;
  int get tapsRemaining => tapsRequired == 0
      ? 0
      : ((tapsRequired - _progress) / effectiveTapPower).ceil();
  double get progressFraction =>
      tapsRequired == 0 ? 0 : _progress / tapsRequired;

  /// Deterministic pacing preview using the same individual attack intervals.
  /// Manual taps are spaced evenly; opening presentation is added by the simulator.
  double? secondsToOpen(double tapsPerSecond) {
    if (!tapsPerSecond.isFinite || tapsPerSecond < 0 || !canTap) return null;
    if (tapsPerSecond == 0 && autoProgressPerSecond == 0) return null;
    bool enough(double seconds) {
      final manual =
          ((seconds * tapsPerSecond + 1e-9).floor() * effectiveTapPower).clamp(
            0,
            1000000000,
          );
      final automatic =
          (_autoProgress +
                  upgrades.damageOver(seconds, _helpers.autoSpeedBonus) *
                      (1 + upgrades.effect(UpgradeEffect.autoPercent)) +
                  1e-9)
              .clamp(0, 1000000000)
              .floor();
      return manual + automatic >= tapsRequired - progress;
    }

    var low = 0.0, high = 1.0;
    while (!enough(high)) {
      high *= 2;
      if (high > 1e20) return null;
    }
    for (var i = 0; i < 64; i++) {
      final middle = (low + high) / 2;
      if (enough(middle)) {
        high = middle;
      } else {
        low = middle;
      }
    }
    return (high * 1000000).ceil() / 1000000;
  }

  bool get canTap => !_resolving && !_openingPending && activePack != null;

  /// Sale value with Golden Dealer bonus.
  int cardSaleValue(CardDefinition card, {double? worldCoins}) =>
      (card.saleValue *
              (worldCoins ?? currentWorld.coins) *
              (1 + _helpers.saleBonus + rebirths.coins))
          .floor()
          .clamp(0, StageConfig.maxMoney);

  double get criticalCoinsChance =>
      upgrades.effect(UpgradeEffect.criticalChance).clamp(0, 1);
  double get criticalCoinsBonus =>
      1 + upgrades.effect(UpgradeEffect.criticalBonus);
  int _lastCriticalCoins = 0;
  int get lastCriticalCoins => _lastCriticalCoins;
  int _saleProceeds(int ordinary) {
    _lastCriticalCoins = 0;
    // One roll per sale action/opening batch. Only ordinary-card proceeds qualify.
    if (ordinary > 0 &&
        criticalCoinsChance > 0 &&
        _generator.random.nextDouble() < criticalCoinsChance) {
      final bonus = (ordinary * criticalCoinsBonus).floor().clamp(
        0,
        StageConfig.maxMoney,
      );
      _lastCriticalCoins = bonus;
      return _add(ordinary, bonus);
    }
    return ordinary;
  }

  int get saleTotal => catalog.cards.fold(0, (total, card) {
    final value = cardSaleValue(card), count = _ownedCards[card.id] ?? 0;
    final amount = value > 0 && count > StageConfig.maxMoney ~/ value
        ? StageConfig.maxMoney
        : value * count;
    return _add(total, amount);
  });

  // Compatibility stubs for old callers. Pack purchasing is retired.
  bool canBuy(String packId) => false;
  bool buyPack(String packId) => false;

  /// One shared activation path: grandfathered paid FIFO first, free RNG second.
  bool ensurePack() {
    if (_resolving || _openingPending || _activePack != null) return false;
    _enterWorld();
    _advanceQueue();
    if (_activePack == null) {
      final pool = catalog.worlds.pool(catalog.packs, catalog.stages, _stage);
      if (pool.isEmpty) {
        throw const FormatException('Stage spawn pool unavailable.');
      }
      final total = pool.fold(0.0, (sum, p) => sum + p.weight);
      var roll = _generator.random.nextDouble() * total;
      for (final pack in pool) {
        roll -= pack.weight;
        if (roll < 0) {
          _activePack = stageValues.scale(
            pack.pack,
            worldDurability: currentWorld.durability,
            worldCoins: currentWorld.coins,
          );
          break;
        }
      }
      _activePack ??= stageValues.scale(
        pool.last.pack,
        worldDurability: currentWorld.durability,
        worldCoins: currentWorld.coins,
      );
      _progress = 0;
    }
    return true;
  }

  /// Finish only the committed result; never calculates or grants rewards.
  bool finishOpening() {
    if (!_openingPending) return false;
    _openingPending = false;
    return ensurePack();
  }

  /// Activate only an already-paid pack. Extra progress never crosses this boundary.
  void _advanceQueue() {
    if (_activePack != null || _queue.isEmpty) return;
    final batch = _queue.first;
    final packId = batch.packId;
    batch.count--;
    if (batch.count == 0) _queue.removeFirst();
    final remaining = storedPackCount(packId) - 1;
    if (remaining == 0) {
      _storedPacks.remove(packId);
    } else {
      _storedPacks[packId] = remaining;
    }
    _activePack = catalog.pack(packId)!;
    _progress = 0;
  }

  /// Commit one pack reward. The controller later advances the opening boundary.
  void _completePack() {
    final count = _generator.cardCount(_activePack!);
    final rewards = List.generate(
      count,
      (_) => _generator.draw(_activePack!, catalog.cards),
    );
    _lastHelper = _rollHelper(_activePack!);
    _lastAutoSale = 0;
    final firstDiscoveries = <bool>[];
    for (final card in rewards) {
      // Read permanent history before awarding this copy; register afterward.
      firstDiscoveries.add(!_discovered.contains(card.id));
      if (_autoSellEnabled) {
        _lastAutoSale += cardSaleValue(
          card,
          worldCoins: _activePack!.coinMultiplier,
        );
      } else {
        _awardCard(card.id, 1);
      }
      _discovered.add(card.id);
    }
    _lastAutoSale = _saleProceeds(_lastAutoSale);
    _credit(_lastAutoSale);
    _lastRewards = List.unmodifiable(rewards);
    _lastFirstDiscoveries = List.unmodifiable(firstDiscoveries);
    _lastOpenedPack = _activePack;
    _packsOpened = _add(_packsOpened, 1);
    _completeStagePack();
    _activePack = null;
    _progress = 0;
    _autoProgress = 0;
    _openingPending = true;
  }

  /// Only the active pack can complete. No progress carries to another pack.
  bool tap() => _applyProgress(effectiveTapPower);

  bool _applyProgress(int amount) {
    if (!canTap) return false;
    if (_progress + amount >= effectiveRequiredProgress) {
      _resolving = true;
      try {
        _completePack();
      } finally {
        _resolving = false;
      }
    } else {
      _progress += amount;
    }
    return true;
  }

  /// Each successful sale removes one owned copy before crediting its value.
  bool sellOne(String cardId) {
    if (isSpecialCard(cardId)) return false;
    if (_resolving || (_ownedCards[cardId] ?? 0) == 0) return false;
    final card = catalog.card(cardId);
    if (card == null) return false;
    final remaining = _ownedCards[cardId]! - 1;
    if (remaining == 0) {
      _ownedCards.remove(cardId);
    } else {
      _ownedCards[cardId] = remaining;
    }
    _credit(_saleProceeds(cardSaleValue(card)));
    return true;
  }

  bool sellAll() {
    if (_resolving || _ownedCards.isEmpty) return false;
    final proceeds = saleTotal;
    _ownedCards.clear();
    _credit(_saleProceeds(proceeds));
    return true;
  }

  /// Reset one run, retaining lifetime history and earned permanent rewards.
  /// The controller performs this on a candidate and persists it before use.
  bool rebirth({required int expectedCount}) {
    if (!canRebirth || rebirths.count != expectedCount) return false;
    final next = rebirths.earn(catalog.prestige);
    final fresh = PackGame(catalog: catalog).toJson();
    loadFromJson({
      ...fresh,
      'rebirth': next.toJson(),
      'worldDiscoveries': _worldDiscoveries.toList(),
      'packsOpened': _packsOpened,
      'discovered': _discovered.toList(),
      'helpers': {for (final id in _helpers.ownedHelperIds) id: 1},
      'musicVolume': musicVolume,
      'effectsVolume': effectsVolume,
      'reducedMotion': _reducedMotion,
      'vibrationEnabled': _vibrationEnabled,
    });
    _lastCriticalCoins = 0;
    _lastHelper = null;
    return true;
  }

  // ── Serialization ──

  Map<String, dynamic> toJson() {
    // Serialize the purchase queue as a list of {packId, count} entries.
    final queueList = _queue
        .map((b) => {'packId': b.packId, 'count': b.count})
        .toList();
    return {
      'spawnLoop': 1,
      'rebirth': rebirths.toJson(),
      'worldDiscoveries': _worldDiscoveries.toList(),
      'stage': _stage,
      'stageProgress': _stageProgress,
      'rewardedThroughStage': _rewardedThrough,
      'stageContract': stageValues.toJson(),
      'openingPending': _openingPending,
      'coins': _coins,
      'tapStrengthLevel': _tapStrengthLevel,
      'autoTapperLevel': _autoTapperLevel,
      'upgradeState': upgrades.toJson(),
      'autoProgress': _autoProgress,
      'automation': {
        'autoSellUnlocked': _autoSellUnlocked,
        'autoSellEnabled': _autoSellEnabled,
        'autoBuyUnlocked': _autoBuyUnlocked,
        'autoBuyEnabled': _autoBuyEnabled,
        'autoBuyPackId': _autoBuyPackId,
      },
      'reducedMotion': _reducedMotion,
      'musicVolume': musicVolume,
      'effectsVolume': effectsVolume,
      'vibrationEnabled': _vibrationEnabled,
      'packsOpened': _packsOpened,
      'lastPurchasedPackId': _lastPurchasedPack?.id,
      'lastOpenedPackId': _lastOpenedPack?.id,
      'ownedCards': Map<String, int>.from(_ownedCards),
      'discovered': _discovered.toList(),
      'helpers': _helpers.toJson(),
      'activePack': _activePack == null
          ? null
          : {
              'packId': _activePack!.id,
              'progress': _progress,
              'scaledRules': {
                'tapsRequired': _activePack!.tapsRequired,
                'minCards': _activePack!.minCards,
                'maxCards': _activePack!.maxCards,
                'worldCoins': _activePack!.coinMultiplier,
              },
            },
      'purchaseQueue': queueList,
    };
  }

  void loadFromJson(Map<String, dynamic> data) {
    final history = data['worldDiscoveries'] ?? <String>[];
    if (history is! List ||
        history.length > 4096 ||
        history.any(
          (id) => id is! String || !WorldConfig.idPattern.hasMatch(id),
        )) {
      throw const FormatException('Invalid world discoveries.');
    }
    final savedRebirth = RebirthProgress.fromJson(data['rebirth']);
    // A changed or offline catalog must not silently delete paid player assets.
    // Reject before mutation; the view model preserves the original save.
    final inventory = data['ownedCards'];
    if (inventory is Map) {
      for (final entry in inventory.entries) {
        if (entry.value is int &&
            entry.value > 0 &&
            catalog.card(entry.key as String) == null) {
          throw const FormatException('Saved card missing from catalog.');
        }
      }
    }
    final discoveries = data['discovered'];
    if (discoveries is List &&
        discoveries.any((id) => id is String && catalog.card(id) == null)) {
      throw const FormatException('Saved discovery missing from catalog.');
    }
    final active = data['activePack'];
    final queue = data['purchaseQueue'];
    final paidPacks = [
      if (active is Map) active,
      if (queue is List) ...queue.whereType<Map>(),
    ];
    for (final paid in paidPacks) {
      if (paid['packId'] is String && catalog.pack(paid['packId']) == null) {
        throw const FormatException('Paid pack missing from catalog.');
      }
    }
    rebirths = savedRebirth;
    _worldDiscoveries
      ..clear()
      ..addAll(history.cast<String>());
    _coins = (data['coins'] as int? ?? catalog.startingCoins).clamp(
      0,
      StageConfig.maxMoney,
    );
    final automation = data['automation'];
    final settings = automation is Map ? automation : const {};
    _autoSellUnlocked = settings['autoSellUnlocked'] == true;
    _autoSellEnabled = _autoSellUnlocked && settings['autoSellEnabled'] == true;
    _autoBuyUnlocked = settings['autoBuyUnlocked'] == true;
    final selected = settings['autoBuyPackId'];
    _autoBuyPackId = selected is String ? selected : 'beginner';
    // Keep an unavailable selection visible; never silently switch tiers.
    _autoBuyEnabled = _autoBuyUnlocked && settings['autoBuyEnabled'] == true;
    _reducedMotion = data['reducedMotion'] == true;
    musicVolume = _readVolume(data['musicVolume'], defaultMusicVolume);
    effectsVolume = _readVolume(data['effectsVolume'], defaultEffectsVolume);
    _vibrationEnabled = data['vibrationEnabled'] == true;
    final legacyTap = (data['tapStrengthLevel'] as int? ?? 0).clamp(
      0,
      maxTapStrengthLevel,
    );
    final legacyAuto = (data['autoTapperLevel'] as int? ?? 0).clamp(
      0,
      maxAutoTapperLevel,
    );
    upgrades = UpgradeProgress.restore(
      catalog.upgrades,
      data['upgradeState'],
      tap: legacyTap,
      auto: legacyAuto,
    );
    _packsOpened = max(0, data['packsOpened'] as int? ?? 0);

    _ownedCards.clear();
    final savedCards = data['ownedCards'];
    if (savedCards is Map) {
      for (final entry in savedCards.entries) {
        final id = entry.key as String;
        final count = entry.value as int? ?? 0;
        if (count > 0 && catalog.card(id) != null) {
          _ownedCards[id] = count;
        }
      }
    }

    _discovered.clear();
    final savedDiscovered = data['discovered'];
    if (savedDiscovered is List) {
      for (final id in savedDiscovered) {
        if (id is String && catalog.card(id) != null) {
          _discovered.add(id);
        }
      }
    }

    final savedHelpers = data['helpers'];
    // An owned card is also known in older/incomplete saves. Never erase the
    // separate permanent history when inventory later reaches zero.
    _discovered.addAll(_ownedCards.keys);
    if (savedHelpers is Map<String, dynamic>) {
      _helpers.loadFrom(
        savedHelpers.map((k, v) => MapEntry(k, v as int? ?? 0)),
      );
    }

    // Missing Phase 9 fields begin at Stage 1; lifetime openings are not replayed.
    final stage = data['stage'] ?? 1;
    final progress = data['stageProgress'] ?? 0;
    final rewarded = data['rewardedThroughStage'] ?? 0;
    if (stage is! int ||
        stage < 1 ||
        stage > StageConfig.maxStage ||
        progress is! int ||
        progress < 0 ||
        rewarded is! int ||
        rewarded < 0 ||
        rewarded > stage ||
        (stage < StageConfig.maxStage && rewarded >= stage)) {
      throw const FormatException('Invalid saved stage progression.');
    }
    final contract = data['stageContract'];
    final values = contract == null
        ? catalog.stages.at(stage)
        : StageValues.fromJson(
            Map<String, dynamic>.from(contract as Map),
            catalog.cards.map((c) => c.id).toSet(),
          );
    if (values.stage != stage || progress >= values.required) {
      throw const FormatException('Invalid saved stage progress.');
    }
    _stage = stage;
    _enterWorld();
    _stageProgress = progress;
    _rewardedThrough = rewarded;
    _stageContract = values;
    _lastCompletedStage = null;
    _lastMilestoneCoins = 0;

    // Restore active pack
    _openingPending = false;
    _activePack = null;
    _progress = 0;
    final savedActive = data['activePack'];
    if (savedActive is Map<String, dynamic>) {
      final packId = savedActive['packId'] as String?;
      final savedProgress = savedActive['progress'] as int? ?? 0;
      if (packId != null && catalog.pack(packId) != null) {
        final original = catalog.pack(packId)!;
        final scaled = savedActive['scaledRules'];
        if (scaled != null) {
          if (scaled is! Map ||
              scaled['tapsRequired'] is! int ||
              scaled['minCards'] is! int ||
              scaled['maxCards'] is! int ||
              (scaled['tapsRequired'] as int) < 1 ||
              (scaled['tapsRequired'] as int) > 1000000000 ||
              (scaled['minCards'] as int) < 1 ||
              (scaled['maxCards'] as int) > 100 ||
              (scaled['maxCards'] as int) < (scaled['minCards'] as int)) {
            throw const FormatException('Invalid frozen pack rules.');
          }
          _activePack = PackDefinition(
            coinMultiplier: scaled['worldCoins'] == null
                ? 1
                : UpgradeCatalog.number(scaled['worldCoins'], .1, 100),
            id: original.id,
            name: original.name,
            price: original.price,
            minCards: scaled['minCards'] as int,
            maxCards: scaled['maxCards'] as int,
            tapsRequired: scaled['tapsRequired'] as int,
            rarityHint: original.rarityHint,
            odds: original.odds,
          );
        } else {
          _activePack = original;
        }
        _progress = savedProgress.clamp(0, effectiveRequiredProgress - 1);
      }
    }

    // Restore purchase queue
    _storedPacks.clear();
    _purchaseQueue = Queue<_PackBatch>();
    final savedQueue = data['purchaseQueue'];
    if (savedQueue is List) {
      for (final entry in savedQueue) {
        if (entry is Map<String, dynamic>) {
          final packId = entry['packId'] as String?;
          final count = entry['count'] as int? ?? 0;
          if (packId != null && count > 0 && catalog.pack(packId) != null) {
            _purchaseQueue!.add(_PackBatch(packId, count));
            _storedPacks.update(
              packId,
              (c) => c + count,
              ifAbsent: () => count,
            );
          }
        }
      }
    }

    final fraction = data['autoProgress'];
    _autoProgress =
        fraction is num && fraction.isFinite && fraction >= 0 && fraction < 1
        ? fraction.toDouble()
        : 0;
    _lastAutoSale = 0;
    _lastRewards = const [];
    _lastFirstDiscoveries = const [];
    _lastHelper = null;
    final purchasedId = data['lastPurchasedPackId'];
    final openedId = data['lastOpenedPackId'];
    _lastPurchasedPack = purchasedId is String
        ? catalog.pack(purchasedId)
        : null;
    _lastOpenedPack = openedId is String ? catalog.pack(openedId) : null;
    // A saved opening already committed its rewards. Skip presentation on load.
    ensurePack();
  }
}

class _PackBatch {
  _PackBatch(this.packId, this.count);
  final String packId;
  int count;
}
