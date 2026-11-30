import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../models/card_definition.dart';
import '../models/pack_game.dart';
import '../models/pack_definition.dart';
import '../services/catalog_repository.dart';

class PackViewModel extends ChangeNotifier {
  PackViewModel({PackGame? game, CatalogRepository? repository})
    : _game = game ?? PackGame() {
    _repository = repository;
  }

  PackGame _game;
  late final CatalogRepository? _repository;
  bool _disposed = false;
  bool isLoading = false;
  String catalogStatus = 'Bundled catalog';
  String? catalogError;
  bool get canReloadCatalog =>
      _repository != null && !isLoading && !sessionStarted;
  bool get sessionStarted =>
      _game.lastPurchasedPack != null || _game.tapStrengthLevel > 0;
  int get tapStrengthLevel => _game.tapStrengthLevel;
  int get tapStrength => _game.tapStrength;
  int get tapUpgradeCost => _game.tapUpgradeCost;
  bool get tapUpgradeMaxed => tapStrengthLevel == PackGame.maxTapStrengthLevel;
  bool get upgradeWouldStrandPlayer => _game.upgradeWouldStrandPlayer;
  bool get canUpgradeTap => !isLoading && _game.canUpgradeTap;
  bool buyTapUpgrade() =>
      canUpgradeTap && _notifyIfChanged(_game.buyTapUpgrade());

  // ── Auto-tapper ──

  int get autoTapperLevel => _game.autoTapperLevel;
  double get autoProgressPerSecond => _game.autoProgressPerSecond;
  int get autoTapperCost => _game.autoTapperCost;
  bool get autoTapperMaxed => _game.autoTapperMaxed;
  bool get canBuyAutoTapper => !isLoading && _game.canBuyAutoTapper;
  bool buyAutoTapper() =>
      canBuyAutoTapper && _notifyIfChanged(_game.buyAutoTapper());

  Ticker? _ticker;

  /// Call once from a [TickerProvider] (e.g. the hosting widget's State)
  /// to start the auto-tapper tick loop.
  void startAutoTicker(TickerProvider provider) {
    if (_ticker != null) return;
    Duration? lastTick;
    _ticker = provider.createTicker((elapsed) {
      final delta = lastTick == null
          ? Duration.zero
          : elapsed - lastTick!;
      lastTick = elapsed;
      if (delta == Duration.zero) return;
      final seconds = delta.inMicroseconds / Duration.microsecondsPerSecond;
      if (_game.applyAutoTap(seconds)) {
        notifyListeners();
      }
    });
    _ticker!.start();
  }

  List<CardDefinition> get cards => _game.catalog.cards;
  List<CardRarity> get rarities => _game.catalog.rarities;
  List<CardDefinition> get lastRewards => _game.lastRewards;
  int get discoveredCount => _game.discovered.length;
  bool isDiscovered(String id) => _game.discovered.contains(id);

  Future<void> loadCatalog() async {
    if (!canReloadCatalog) return;
    isLoading = true;
    catalogError = null;
    notifyListeners();
    try {
      final catalog = await _repository!.load();
      if (_disposed) return;
      _game = PackGame(catalog: catalog);
      catalogStatus = 'Local admin catalog • v${catalog.version}';
    } catch (error) {
      if (_disposed) return;
      catalogError = error is FormatException
          ? error.message
          : 'Cannot reach the local admin. Check the server and try again.';
      catalogStatus = _game.catalog.version == 0
          ? 'Bundled catalog • offline fallback'
          : 'Keeping catalog v${_game.catalog.version}';
    } finally {
      if (!_disposed) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.dispose();
    _repository?.close();
    super.dispose();
  }

  int get progress => _game.progress;
  int get tapsRequired => _game.tapsRequired;
  int get tapsRemaining => _game.tapsRemaining;
  int get packsOpened => _game.packsOpened;
  double get progressFraction => _game.progressFraction;
  CardDefinition? get lastCard => _game.lastCard;
  int get coins => _game.coins;
  PackDefinition? get activePack => _game.activePack;
  PackDefinition? get lastPurchasedPack => _game.lastPurchasedPack;
  PackDefinition? get repeatPack => _game.lastOpenedPack ?? lastPurchasedPack;
  int get storedPackTotal => _game.storedPackTotal;
  int storedPackCount(String packId) => _game.storedPackCount(packId);
  int get packTotal => _game.packTotal;
  int packCount(String packId) => _game.packCount(packId);
  PackDefinition? get nextPack => _game.nextPack;
  bool get canTap => !isLoading && _game.canTap;
  List<PackDefinition> get packs => _game.catalog.packs;
  List<CardDefinition> get ownedCards =>
      cards.where((card) => ownedCount(card.id) > 0).toList(growable: false);
  int get saleTotal => _game.saleTotal;
  int ownedCount(String cardId) => _game.ownedCards[cardId] ?? 0;
  bool canBuy(String packId) => !isLoading && _game.canBuy(packId);

  bool buyPack(String packId) =>
      canBuy(packId) && _notifyIfChanged(_game.buyPack(packId));
  bool buySamePack() {
    final pack = repeatPack;
    return pack != null && buyPack(pack.id);
  }

  bool sellOne(String cardId) => _notifyIfChanged(_game.sellOne(cardId));
  bool sellAll() => _notifyIfChanged(_game.sellAll());

  void tapPack() {
    if (canTap) _notifyIfChanged(_game.tap());
  }

  bool _notifyIfChanged(bool changed) {
    if (changed) notifyListeners();
    return changed;
  }
}
