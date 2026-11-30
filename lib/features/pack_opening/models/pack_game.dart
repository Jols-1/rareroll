import 'dart:collection';

import '../services/card_generator.dart';
import 'card_definition.dart';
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
  /// +0.5 progress per second per level.
  double get autoProgressPerSecond => 0.5 * _autoTapperLevel;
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
      if (_progress + 1 >= tapsRequired) {
        _resolving = true;
        try {
          final count = _generator.cardCount(_activePack!);
          final rewards = List.generate(
            count,
            (_) => _generator.draw(_activePack!, catalog.cards),
          );
          for (final card in rewards) {
            _ownedCards.update(card.id, (c) => c + 1, ifAbsent: () => 1);
            _discovered.add(card.id);
          }
          _lastRewards = List.unmodifiable(rewards);
          _lastOpenedPack = _activePack;
          _packsOpened++;
          _activePack = null;
          _progress = 0;
          _advanceQueue();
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
  int get tapsRequired => activePack?.tapsRequired ?? 0;
  int get tapsRemaining => ((tapsRequired - _progress) / tapStrength).ceil();
  double get progressFraction =>
      tapsRequired == 0 ? 0 : _progress / tapsRequired;
  bool get canTap => !_resolving && activePack != null;
  int get saleTotal => catalog.cards.fold(
    0,
    (total, card) => total + card.saleValue * (_ownedCards[card.id] ?? 0),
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

  /// Only the active paid pack can complete. No progress carries to another pack.
  bool tap() {
    if (!canTap) return false;
    if (_progress + tapStrength >= tapsRequired) {
      _resolving = true;
      try {
        final count = _generator.cardCount(_activePack!);
        final rewards = List.generate(
          count,
          (_) => _generator.draw(_activePack!, catalog.cards),
        );
        // Resolve the whole opening before changing inventory: no partial rewards.
        for (final card in rewards) {
          _ownedCards.update(card.id, (count) => count + 1, ifAbsent: () => 1);
          _discovered.add(card.id);
        }
        _lastRewards = List.unmodifiable(rewards);
        _lastOpenedPack = _activePack;
        _packsOpened++;
        _activePack = null;
        _progress = 0;
        _advanceQueue();
      } finally {
        _resolving = false;
      }
    } else {
      _progress += tapStrength;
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
    _coins += card.saleValue;
    return true;
  }

  bool sellAll() {
    if (_resolving || _ownedCards.isEmpty) return false;
    final proceeds = saleTotal;
    _ownedCards.clear();
    _coins += proceeds;
    return true;
  }
}

class _PackBatch {
  _PackBatch(this.packId, this.count);
  final String packId;
  int count;
}
