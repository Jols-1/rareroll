import 'dart:collection';
import 'dart:math';

import '../services/card_generator.dart';
import 'card_definition.dart';
import 'helper_definition.dart';
import 'pack_definition.dart';
import 'game_catalog.dart';

/// Pure Dart gameplay rules, independent of widgets and animation timing.
class PackGame {
  PackGame({CardGenerator? generator, GameCatalog? catalog})
    : _generator = generator ?? CardGenerator(),
      catalog = catalog ?? GameCatalog.starter() {
    _coins = this.catalog.startingCoins;
  }

  final CardGenerator _generator;
  final GameCatalog catalog;
  int _coins = PackCatalog.startingCoins;
  int _tapStrengthLevel = 0;
  static const maxTapStrengthLevel = 10;
  int get tapStrengthLevel => _tapStrengthLevel;
  int get tapStrength => 1 + _tapStrengthLevel;
  /// Effective manual tap power with helper bonus.
  int get effectiveTapPower =>
      ((1 + _tapStrengthLevel) * (1 + _helpers.manualTapBonus)).floor();
  int get tapUpgradeCost => 30 * (1 << _tapStrengthLevel);
  bool get upgradeWouldStrandPlayer =>
      _activePack == null &&
      _storedPacks.isEmpty &&
      _coins - tapUpgradeCost + saleTotal < catalog.pack('beginner')!.price;
  bool get canUpgradeTap =>
      !_resolving &&
      _tapStrengthLevel < maxTapStrengthLevel &&
      _coins >= tapUpgradeCost &&
      !upgradeWouldStrandPlayer;

  bool buyTapUpgrade() {
    if (!canUpgradeTap) return false;
    _coins -= tapUpgradeCost;
    _tapStrengthLevel++;
    return true;
  }

  // ── Auto-tapper ──

  int _autoTapperLevel = 0;
  static const maxAutoTapperLevel = 10;
  int get autoTapperLevel => _autoTapperLevel;
  /// +0.5 progress per second per level, boosted by Clockwork Owl helper.
  double get autoProgressPerSecond =>
      0.5 * _autoTapperLevel * (1 + _helpers.autoSpeedBonus);
  int get autoTapperCost => 200 * (1 << _autoTapperLevel);
  bool get autoTapperMaxed => _autoTapperLevel >= maxAutoTapperLevel;
  bool get canBuyAutoTapper =>
      !_resolving &&
      !autoTapperMaxed &&
      _coins >= autoTapperCost;

  bool buyAutoTapper() {
    if (!canBuyAutoTapper) return false;
    _coins -= autoTapperCost;
    _autoTapperLevel++;
    return true;
  }

  /// Fractional progress accumulator for sub-integer auto-tap increments.
  double _autoProgress = 0;

  /// Apply elapsed-time auto-tapper progress. Returns true if game state changed.
  bool applyAutoTap(double deltaSeconds) {
    if (_autoTapperLevel == 0 || !canTap) return false;
    _autoProgress += autoProgressPerSecond * deltaSeconds;
    if (_autoProgress < 1) return false;
    final wholeTaps = _autoProgress.toInt();
    _autoProgress -= wholeTaps;
    bool changed = false;
    for (int i = 0; i < wholeTaps; i++) {
      // Use tap strength of 1 per auto-tick (auto-tapper has its own rate).
      if (_progress + 1 >= effectiveRequiredProgress) {
        _resolving = true;
        try {
          _completePack();
        } finally {
          _resolving = false;
        }
        changed = true;
        if (_activePack == null) break; // no more packs to open
      } else {
        _progress += 1;
        changed = true;
      }
    }
    return changed;
  }

  // ── Helpers ──

  final HelperInventory _helpers = HelperInventory();
  HelperInventory get helpers => _helpers;
  HelperDefinition? _lastHelper;
  HelperDefinition? get lastHelper => _lastHelper;

  /// Helper drop chances per pack tier (independent bonus roll).
  static const _helperChances = <String, double>{
    'beginner': 0,
    'basic': 0.002,
    'advanced': 0.005,
    'premium': 0.01,
    'legendary': 0.02,
  };

  /// Roll for a helper card bonus. Returns the awarded helper or null.
  HelperDefinition? _rollHelper(PackDefinition pack) {
    final chance = _helperChances[pack.id] ?? 0;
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
  int _progress = 0;
  int _packsOpened = 0;
  List<CardDefinition> _lastRewards = const [];
  final Set<String> _discovered = {};

  int get coins => _coins;
  PackDefinition? get activePack {
    _advanceQueue();
    return _activePack;
  }

  PackDefinition? get nextPack {
    _advanceQueue();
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
  int get progress => _progress;
  int get packsOpened => _packsOpened;
  CardDefinition? get lastCard => _lastRewards.firstOrNull;
  List<CardDefinition> get lastRewards => _lastRewards;
  Set<String> get discovered => Set.unmodifiable(_discovered);

  /// Effective required progress with Pack Whisperer reduction.
  int get effectiveRequiredProgress {
    final base = activePack?.tapsRequired ?? 0;
    return max(1, (base * (1 - _helpers.progressReduction)).ceil());
  }
  int get tapsRequired => effectiveRequiredProgress;
  int get tapsRemaining => tapsRequired == 0
      ? 0
      : ((tapsRequired - _progress) / effectiveTapPower).ceil();
  double get progressFraction =>
      tapsRequired == 0 ? 0 : _progress / tapsRequired;
  bool get canTap => !_resolving && activePack != null;

  /// Sale value with Golden Dealer bonus.
  int cardSaleValue(CardDefinition card) =>
      (card.saleValue * (1 + _helpers.saleBonus)).floor();

  int get saleTotal => catalog.cards.fold(
    0,
    (total, card) => total + cardSaleValue(card) * (_ownedCards[card.id] ?? 0),
  );

  bool canBuy(String packId) {
    final pack = catalog.pack(packId);
    return !_resolving &&
        pack != null &&
        pack.available &&
        _coins >= pack.price;
  }

  /// Each purchase charges once and joins the end of the paid pack queue.
  bool buyPack(String packId) {
    if (!canBuy(packId)) return false;
    final pack = catalog.pack(packId)!;
    final queue = _queue;
    _coins -= pack.price;
    if (queue.isNotEmpty && queue.last.packId == packId) {
      queue.last.count++;
    } else {
      queue.add(_PackBatch(packId, 1));
    }
    _storedPacks.update(packId, (count) => count + 1, ifAbsent: () => 1);
    _lastPurchasedPack = pack;
    _advanceQueue();
    return true;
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

  /// Complete the current pack: award cards, roll for helper, advance queue.
  void _completePack() {
    final count = _generator.cardCount(_activePack!);
    final rewards = List.generate(
      count,
      (_) => _generator.draw(_activePack!, catalog.cards),
    );
    for (final card in rewards) {
      _ownedCards.update(card.id, (count) => count + 1, ifAbsent: () => 1);
      _discovered.add(card.id);
    }
    _lastRewards = List.unmodifiable(rewards);
    _lastHelper = _rollHelper(_activePack!);
    _lastOpenedPack = _activePack;
    _packsOpened++;
    _activePack = null;
    _progress = 0;
    _advanceQueue();
  }

  /// Only the active paid pack can complete. No progress carries to another pack.
  bool tap() {
    if (!canTap) return false;
    if (_progress + effectiveTapPower >= effectiveRequiredProgress) {
      _resolving = true;
      try {
        _completePack();
      } finally {
        _resolving = false;
      }
    } else {
      _progress += effectiveTapPower;
    }
    return true;
  }

  /// Each successful sale removes one owned copy before crediting its value.
  bool sellOne(String cardId) {
    if (_resolving || (_ownedCards[cardId] ?? 0) == 0) return false;
    final card = catalog.cards.where((card) => card.id == cardId).firstOrNull;
    if (card == null) return false;
    final remaining = _ownedCards[cardId]! - 1;
    if (remaining == 0) {
      _ownedCards.remove(cardId);
    } else {
      _ownedCards[cardId] = remaining;
    }
    _coins += cardSaleValue(card);
    return true;
  }

  bool sellAll() {
    if (_resolving || _ownedCards.isEmpty) return false;
    final proceeds = saleTotal;
    _ownedCards.clear();
    _coins += proceeds;
    return true;
  }

  // ── Serialization ──

  Map<String, dynamic> toJson() {
    // Serialize the purchase queue as a list of {packId, count} entries.
    final queueList = _queue.map((b) => {'packId': b.packId, 'count': b.count}).toList();
    return {
      'coins': _coins,
      'tapStrengthLevel': _tapStrengthLevel,
      'autoTapperLevel': _autoTapperLevel,
      'packsOpened': _packsOpened,
      'ownedCards': Map<String, int>.from(_ownedCards),
      'discovered': _discovered.toList(),
      'helpers': _helpers.toJson(),
      'activePack': _activePack == null
          ? null
          : {
              'packId': _activePack!.id,
              'progress': _progress,
            },
      'purchaseQueue': queueList,
    };
  }

  void loadFromJson(Map<String, dynamic> data) {
    _coins = data['coins'] as int? ?? catalog.startingCoins;
    _tapStrengthLevel = (data['tapStrengthLevel'] as int? ?? 0)
        .clamp(0, maxTapStrengthLevel);
    _autoTapperLevel = (data['autoTapperLevel'] as int? ?? 0)
        .clamp(0, maxAutoTapperLevel);
    _packsOpened = data['packsOpened'] as int? ?? 0;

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
    if (savedHelpers is Map<String, dynamic>) {
      _helpers.loadFrom(savedHelpers.map((k, v) => MapEntry(k, v as int? ?? 0)));
    }

    // Restore active pack
    _activePack = null;
    _progress = 0;
    final savedActive = data['activePack'];
    if (savedActive is Map<String, dynamic>) {
      final packId = savedActive['packId'] as String?;
      final savedProgress = savedActive['progress'] as int? ?? 0;
      if (packId != null && catalog.pack(packId) != null) {
        _activePack = catalog.pack(packId);
        _progress = savedProgress.clamp(0, _activePack!.tapsRequired - 1);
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
            _storedPacks.update(packId, (c) => c + count, ifAbsent: () => count);
          }
        }
      }
    }

    _autoProgress = 0;
    _lastRewards = const [];
    _lastHelper = null;
    _lastPurchasedPack = null;
    _lastOpenedPack = null;
  }
}

class _PackBatch {
  _PackBatch(this.packId, this.count);
  final String packId;
  int count;
}
