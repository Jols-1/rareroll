import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../models/card_definition.dart';
import '../models/helper_definition.dart';
import '../models/pack_game.dart';
import '../models/opening_sequence.dart';
import '../models/pack_definition.dart';
import '../models/upgrade_catalog.dart';
import '../models/upgrade_progress.dart';
import '../models/prestige_config.dart';
import '../models/world_config.dart';
import '../services/catalog_repository.dart';
import '../services/save_repository.dart';

enum GameFeedbackKind { manual, automatic, sale, purchase }

/// One committed pack result, including history captured before each discovery.
class OpeningPresentation {
  const OpeningPresentation(this.cards, this.firstDiscoveries, this.packTierId);
  final List<CardDefinition> cards;
  final List<bool> firstDiscoveries;
  final String packTierId;
}

/// A replaceable presentation event, never persisted or used to grant rewards.
class GameFeedback {
  const GameFeedback({
    required this.serial,
    required this.kind,
    required this.progress,
    required this.coinDelta,
    required this.earnings,
    required this.discoveries,
    required this.completed,
    this.packTierId,
    this.tapPosition,
    this.upgrade = false,
    this.completedStage,
    this.milestoneCoins = 0,
  });
  final int serial, progress, coinDelta, earnings, discoveries;
  final GameFeedbackKind kind;
  final bool completed;
  final bool upgrade;
  final int? completedStage;
  final int milestoneCoins;
  final String? packTierId;
  final ({double x, double y})? tapPosition;
}

class PackViewModel extends ChangeNotifier {
  PackViewModel({
    PackGame? game,
    CatalogRepository? repository,
    SaveRepository? saveRepository,
  }) : _game = game ?? PackGame() {
    _repository = repository;
    _saveRepository = saveRepository;
  }

  PackGame _game;
  GameFeedback? _feedback;
  GameFeedback? get feedback => _feedback;
  int _feedbackSerial = 0;
  Timer? _openingTimer;
  CatalogSnapshot? _stagedCatalog;

  void _scheduleNextPack() {
    _openingTimer?.cancel();
    final duration = reducedMotion
        ? Duration.zero
        : OpeningSequence.duration(lastRewards, lastFirstDiscoveries);
    _openingTimer = Timer(duration, () {
      if (_disposed || !_game.openingPending) return;
      _openingTimer = null;
      // Activate a verified catalog only at an empty paid-queue boundary.
      final staged = _stagedCatalog;
      if (staged != null && storedPackTotal == 0) {
        try {
          final replacement = PackGame(catalog: staged.catalog);
          replacement.loadFromJson(_game.toJson());
          _game = replacement;
          _catalogSnapshot = staged;
          _stagedCatalog = null;
          catalogStatus = 'Published catalog / v${staged.catalog.version}';
        } on FormatException {
          // Preserve inventory and the complete existing rules on incompatibility.
        }
      }
      _game.finishOpening();
      _notifyIfChanged(true);
    });
  }

  final openingEvents = ValueNotifier<OpeningPresentation?>(null);

  bool _act(
    bool Function() action,
    GameFeedbackKind kind, {
    bool progressAction = false,
    bool upgrade = false,
    ({double x, double y})? tapPosition,
  }) {
    final oldCoins = coins, oldProgress = progress, oldRequired = tapsRequired;
    final oldOpened = packsOpened, oldDiscoveries = discoveredCount;
    final oldPackTotal = packTotal;
    final tier = activePack?.id;
    final changed = action();
    if (!changed) return false;
    final completed = packsOpened != oldOpened;
    _feedback = GameFeedback(
      serial: ++_feedbackSerial,
      kind: kind,
      upgrade: upgrade,
      coinDelta: coins - oldCoins,
      earnings: kind == GameFeedbackKind.sale
          ? coins - oldCoins
          : completed
          ? lastAutoSale
          : 0,
      progress: progressAction
          ? (completed ? oldRequired - oldProgress : progress - oldProgress)
          : 0,
      discoveries: discoveredCount - oldDiscoveries,
      completed: completed,
      completedStage: completed ? _game.lastCompletedStage : null,
      milestoneCoins: completed ? _game.lastMilestoneCoins : 0,
      packTierId: completed ? tier : null,
      tapPosition: tapPosition,
    );
    if (completed) {
      _scheduleNextPack();
      openingEvents.value = OpeningPresentation(
        lastRewards,
        lastFirstDiscoveries,
        tier ?? repeatPack!.id,
      );
    }
    return _notifyIfChanged(
      true,
      immediate: !progressAction || completed || packTotal != oldPackTotal,
    );
  }

  late final CatalogRepository? _repository;
  SaveRepository? _saveRepository;
  bool _disposed = false;
  bool isLoading = false;
  bool isSaving = false;
  bool _restoredSave = false;
  bool _saveBlocked = false;
  CatalogSnapshot? _catalogSnapshot;
  int _catalogEpoch = 0;
  bool get saveBlocked => _saveBlocked;
  String catalogStatus = 'Bundled catalog';
  String? catalogError;
  String? saveStatus;
  bool get canReloadCatalog =>
      _repository != null && !isLoading && !sessionStarted;
  bool get sessionStarted =>
      _game.upgrades.offers.any((d) => _game.upgrades.level(d.id) > 0) ||
      packsOpened > 0 ||
      progress > 0 ||
      _restoredSave ||
      _game.lastPurchasedPack != null ||
      _game.tapStrengthLevel > 0 ||
      _game.autoTapperLevel > 0 ||
      _game.autoSellUnlocked ||
      _game.autoBuyUnlocked;
  bool get autoSellUnlocked => _game.autoSellUnlocked;
  double specialCardDropChance(String packId) =>
      _game.specialCardDropChance(packId);
  bool get autoSellEnabled => _game.autoSellEnabled;
  bool get autoBuyUnlocked => _game.autoBuyUnlocked;
  bool get autoBuyEnabled => _game.autoBuyEnabled;
  bool get canUnlockAutoSell => !isLoading && _game.canUnlockAutoSell;
  bool get canUnlockAutoBuy => !isLoading && _game.canUnlockAutoBuy;
  PackDefinition? get autoBuyPack => _game.autoBuyPack;
  String get autoBuyPackId => _game.autoBuyPackId;
  int get lastAutoSale => _game.lastAutoSale;
  bool get reducedMotion => _game.reducedMotion;
  double get musicVolume => _game.musicVolume;
  double get effectsVolume => _game.effectsVolume;
  void setMusicVolume(double value) => _setVolume(value, music: true);
  void setEffectsVolume(double value) => _setVolume(value, music: false);

  void _setVolume(double value, {required bool music}) {
    if (isLoading ||
        !value.isFinite ||
        value < 0 ||
        value > 1 ||
        value == (music ? musicVolume : effectsVolume)) {
      return;
    }
    if (music) {
      _game.musicVolume = value;
    } else {
      _game.effectsVolume = value;
    }
    _notifyIfChanged(true);
  }

  bool get vibrationEnabled => _game.vibrationEnabled;
  bool setVibrationEnabled(bool value) =>
      !isLoading && _notifyIfChanged(_game.setVibrationEnabled(value));

  bool get hasProgress =>
      _game.upgrades.offers.any((d) => _game.upgrades.level(d.id) > 0) ||
      storedPackTotal > 0 ||
      progress > 0 ||
      packsOpened > 0 ||
      ownedCardTotal > 0 ||
      discoveredCount > 0 ||
      tapStrengthLevel > 0 ||
      autoTapperLevel > 0 ||
      autoSellUnlocked ||
      autoBuyUnlocked ||
      coins != _game.catalog.startingCoins ||
      HelperDefinition.all.any((card) => helpers.has(card.id));
  bool unlockAutoSell() =>
      !isLoading &&
      _act(_game.unlockAutoSell, GameFeedbackKind.purchase, upgrade: true);
  bool unlockAutoBuy() =>
      !isLoading &&
      _act(_game.unlockAutoBuy, GameFeedbackKind.purchase, upgrade: true);
  bool setAutoSellEnabled(bool value) =>
      !isLoading && _notifyIfChanged(_game.setAutoSellEnabled(value));
  bool setAutoBuyEnabled(bool value) =>
      !isLoading &&
      _act(() => _game.setAutoBuyEnabled(value), GameFeedbackKind.automatic);
  bool selectAutoBuyPack(String id) =>
      !isLoading && _notifyIfChanged(_game.selectAutoBuyPack(id));
  bool setReducedMotion(bool value) =>
      !isLoading && _notifyIfChanged(_game.setReducedMotion(value));

  int get tapStrengthLevel => _game.tapStrengthLevel;
  int get tapStrength => _game.effectiveTapPower;
  int get nextTapStrength => _game.nextEffectiveTapPower;
  int get maxTapStrengthLevel => _game.tapLevelLimit;
  int get baseTapStrength => _game.tapStrength;
  int get tapUpgradeCost => _game.tapUpgradeCost;
  bool get tapUpgradeMaxed => tapStrengthLevel >= maxTapStrengthLevel;
  bool get upgradeWouldStrandPlayer => _game.upgradeWouldStrandPlayer;
  bool get canUpgradeTap => !isLoading && _game.canUpgradeTap;
  bool buyTapUpgrade() {
    if (!canUpgradeTap) return false;
    final result = _act(
      _game.buyTapUpgrade,
      GameFeedbackKind.purchase,
      upgrade: true,
    );
    return result;
  }

  // ── Auto-tapper ──

  int get autoTapperLevel => _game.autoTapperLevel;
  double get autoProgressPerSecond => _game.autoProgressPerSecond;
  double get nextAutoProgressPerSecond => _game.nextAutoProgressPerSecond;
  int get maxAutoTapperLevel => _game.autoLevelLimit;
  int get autoTapperCost => _game.autoTapperCost;
  bool get autoTapperMaxed => _game.autoTapperMaxed;
  bool get canBuyAutoTapper => !isLoading && _game.canBuyAutoTapper;
  bool buyAutoTapper() {
    if (!canBuyAutoTapper) return false;
    final result = _act(
      _game.buyAutoTapper,
      GameFeedbackKind.purchase,
      upgrade: true,
    );
    return result;
  }

  Ticker? _ticker;
  Duration? _lastTick;
  bool _automationSuspended = false;

  /// Call once from a [TickerProvider] (e.g. the hosting widget's State)
  /// to start the auto-tapper tick loop.
  void startAutoTicker(TickerProvider provider) {
    if (_ticker != null) return;
    _ticker = provider.createTicker((elapsed) {
      final delta = _lastTick == null ? Duration.zero : elapsed - _lastTick!;
      _lastTick = elapsed;
      if (delta == Duration.zero) return;
      final seconds = delta.inMicroseconds / Duration.microsecondsPerSecond;
      advanceAutomation(seconds);
    });
    _syncTicker();
  }

  void advanceAutomation(double seconds) {
    if (_disposed || isLoading || _saveBlocked || _automationSuspended) return;
    _act(
      () => _game.applyAutoTap(seconds),
      GameFeedbackKind.automatic,
      progressAction: true,
    );
    _syncTicker();
  }

  void _syncTicker() {
    final shouldRun =
        !_disposed &&
        !isLoading &&
        !_saveBlocked &&
        !_automationSuspended &&
        autoProgressPerSecond > 0 &&
        _game.canTap;
    if (shouldRun && _ticker != null && !_ticker!.isActive) {
      _lastTick = null;
      _ticker!.start();
    } else if (!shouldRun && _ticker?.isActive == true) {
      _ticker!.stop();
      _lastTick = null;
    }
  }

  void setAutomationSuspended(bool value) {
    _automationSuspended = value;
    _lastTick = null;
    _syncTicker();
    if (value) unawaited(forceSave());
  }

  void stopAutoTicker() {
    _ticker?.dispose();
    _ticker = null;
    _lastTick = null;
  }

  // ── Helpers ──

  HelperInventory get helpers => _game.helpers;
  HelperDefinition? get lastHelper => _game.lastHelper;

  List<CardDefinition> get cards => _game.catalog.cards;
  List<CardRarity> get rarities => _game.catalog.rarities;
  List<CardDefinition> get lastRewards => _game.lastRewards;
  int get discoveredCount => _game.discoveredCount;
  bool isDiscovered(String id) => _game.isDiscovered(id);
  List<bool> get lastFirstDiscoveries => _game.lastFirstDiscoveries;

  Future<void> loadCatalog() async {
    if (!canReloadCatalog) return;
    isLoading = true;
    catalogError = null;
    notifyListeners();
    try {
      final snapshot = await _repository!.synchronize();
      if (_disposed) return;
      _game = PackGame(catalog: snapshot.catalog);
      _catalogSnapshot = snapshot;
      catalogStatus = 'Published catalog • v${snapshot.catalog.version}';
    } catch (error) {
      if (_disposed) return;
      catalogError = error is FormatException
          ? error.message
          : 'Configuration unavailable. Keeping the local catalog.';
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

  /// Stages updates without holding startup or changing a paid game's rules.
  Future<void> synchronizeCatalog() async {
    final repository = _repository;
    if (repository == null || _disposed) return;
    final epoch = _catalogEpoch;
    try {
      final snapshot = await repository.synchronize();
      if (_disposed || epoch != _catalogEpoch) return;
      if (_saveBlocked) {
        // A matching snapshot may now be available for a previously blocked save.
        await loadSave();
      } else if (!isLoading && !sessionStarted && !hasProgress) {
        _game = PackGame(catalog: snapshot.catalog);
        _catalogSnapshot = snapshot;
        catalogStatus = 'Published catalog • v${snapshot.catalog.version}';
      } else if (_game.catalog.version != snapshot.catalog.version) {
        _stagedCatalog = snapshot;
        catalogStatus =
            'Catalog v${_game.catalog.version} • update ready after paid packs';
      }
      catalogError = null;
    } catch (_) {
      if (_disposed || epoch != _catalogEpoch) return;
      catalogError = 'Offline • keeping the verified local catalog';
    }
    if (!_disposed) notifyListeners();
  }

  // ── Save/Load ──

  Future<void> loadSave() async {
    if (isLoading || _disposed) return;
    final repo = _saveRepository;
    if (repo == null && _repository == null) return;
    ++_catalogEpoch;
    _openingTimer?.cancel();
    isLoading = true;
    notifyListeners();
    try {
      final data = await repo?.load();
      if (_disposed) return;
      final catalogs = _repository;
      var catalog = _game.catalog;
      if (catalogs != null && catalogs.persistent) {
        final savedReference = data?['catalogRef'];
        if (savedReference != null && savedReference is! Map<String, dynamic>) {
          throw const FormatException('Invalid saved catalog reference.');
        }
        CatalogSnapshot? selected;
        if (savedReference != null) {
          selected = await catalogs.cached(
            reference: savedReference as Map<String, dynamic>,
          );
        } else {
          // Unpinned existing saves use the approved Flutter baseline. Remote-only
          // IDs fail restoration intact rather than guessing a historical release.
          selected = catalogs.bundled();
        }
        try {
          final latest = await catalogs.cached();
          final queue = data?['purchaseQueue'];
          final paid =
              data?['activePack'] != null ||
              (queue is List && queue.isNotEmpty);
          if (latest != null && !paid) {
            if (data != null) {
              PackGame(catalog: latest.catalog).loadFromJson(data);
            }
            selected = latest;
          }
        } on FormatException {
          // Keep the save's own complete rules if an update is incompatible.
        } catch (_) {
          /* A cache read failure keeps the save's own snapshot. */
        }
        _catalogSnapshot = selected;
        catalog = selected!.catalog;
        catalogStatus = catalog.version == 0
            ? 'Bundled catalog • offline ready'
            : 'Cached catalog • v${catalog.version}';
      }
      if (data != null) {
        final restored = PackGame(catalog: catalog);
        restored.loadFromJson(data);
        _game = restored;
        _feedback = null;
        openingEvents.value = null;
        _restoredSave = true;
        saveStatus = 'Save restored';
      } else {
        if (_catalogSnapshot != null) _game = PackGame(catalog: catalog);
        saveStatus = 'New game';
      }
      _saveBlocked = false;
    } catch (_) {
      if (_disposed) return;
      _saveBlocked = true;
      saveStatus = 'Could not load save. Original data kept; saving is paused.';
    } finally {
      if (!_disposed) {
        isLoading = false;
        _syncTicker();
        notifyListeners();
      }
    }
  }

  Timer? _saveTimer;
  Future<void> _saveChain = Future<void>.value();

  void _debounceSave() {
    if (_saveRepository == null || _saveBlocked || _disposed) return;
    // A bounded interval, not a reset-on-every-tick debounce that never fires.
    _saveTimer ??= Timer(const Duration(milliseconds: 500), () {
      _saveTimer = null;
      unawaited(_performSave());
    });
  }

  Future<void> _performSave() {
    final repo = _saveRepository;
    if (repo == null || _disposed || _saveBlocked || isLoading) {
      return _saveChain;
    }
    final snapshot = _game.toJson();
    final catalogSnapshot = _catalogSnapshot;
    if (catalogSnapshot != null) {
      snapshot['catalogRef'] = Map<String, dynamic>.from(
        catalogSnapshot.reference,
      );
    }
    _saveChain = _saveChain.then((_) async {
      isSaving = true;
      try {
        if (catalogSnapshot != null) {
          await _repository?.preserve(catalogSnapshot);
        }
        await repo.save(snapshot);
        saveStatus = 'Saved';
      } catch (_) {
        saveStatus = 'Save failed. Retry in Settings.';
      } finally {
        isSaving = false;
        if (!_disposed) notifyListeners();
      }
    });
    return _saveChain;
  }

  /// Force an immediate save (e.g. on important transactions).
  Future<void> forceSave() async {
    _saveTimer?.cancel();
    _saveTimer = null;
    await _performSave();
  }

  RebirthProgress get rebirthProgress => _game.rebirths;
  PrestigeConfig get prestigeRules => _game.catalog.prestige;
  int get rebirthRequirement => _game.rebirthRequirement;
  int get rebirthStartingCoins => _game.catalog.startingCoins;
  bool get canRebirth =>
      !isLoading &&
      !_disposed &&
      !_saveBlocked &&
      _saveRepository != null &&
      _game.canRebirth;

  /// Single-flight durable replacement. Old queued writes finish before this
  /// snapshot; no gameplay or reset can write over it while it is being saved.
  Future<bool> rebirth({required int expectedCount}) async {
    if (!canRebirth || expectedCount != rebirthProgress.count) return false;
    isLoading = true;
    ++_catalogEpoch;
    _saveTimer?.cancel();
    _saveTimer = null;
    _openingTimer?.cancel();
    _syncTicker();
    notifyListeners();
    try {
      await _saveChain;
      if (_disposed) return false;
      final candidate = PackGame(catalog: _game.catalog)
        ..loadFromJson(_game.toJson());
      if (!candidate.rebirth(expectedCount: expectedCount)) return false;
      final snapshot = candidate.toJson();
      final catalogSnapshot = _catalogSnapshot;
      if (catalogSnapshot != null) {
        await _repository?.preserve(catalogSnapshot);
        snapshot['catalogRef'] = Map<String, dynamic>.from(
          catalogSnapshot.reference,
        );
      }
      // One complete envelope, never a clear followed by a second write.
      await _saveRepository!.save(snapshot);
      _game = candidate;
      if (_disposed) return true;
      _feedback = null;
      openingEvents.value = null;
      _restoredSave = true;
      saveStatus = 'Rebirth saved. A new run begins.';
      return true;
    } catch (_) {
      // A write may have reached storage before its Future failed. Do not
      // overwrite that potentially committed rebirth with the old run.
      _saveBlocked = true;
      saveStatus =
          'Rebirth save unconfirmed. Retry loading saved progress in Settings.';
      return false;
    } finally {
      isLoading = false;
      if (!_disposed) {
        _syncTicker();
        notifyListeners();
      }
    }
  }

  Future<void> clearSave() async {
    if (isLoading || _disposed) return;
    isLoading = true;
    _openingTimer?.cancel();
    ++_catalogEpoch;
    _saveTimer?.cancel();
    _saveTimer = null;
    _syncTicker();
    notifyListeners();
    try {
      await _saveChain;
      await _saveRepository?.clear();
      if (_disposed) return;
      _game = PackGame(catalog: _game.catalog);
      _feedback = null;
      openingEvents.value = null;
      _restoredSave = false;
      _saveBlocked = false;
      saveStatus = 'Save cleared';
    } catch (_) {
      saveStatus = 'Could not clear save. Progress kept.';
      if (_game.openingPending) _scheduleNextPack();
    } finally {
      isLoading = false;
      _syncTicker();
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _openingTimer?.cancel();
    _saveTimer?.cancel();
    stopAutoTicker();
    _repository?.close();
    openingEvents.dispose();
    super.dispose();
  }

  WorldDefinition get currentWorld => _game.currentWorld;
  WorldDefinition? get nextWorld => _game.nextWorld;
  Set<String> get worldDiscoveries => _game.worldDiscoveries;
  int get stage => _game.stage;
  List<UpgradeShop> get upgradeShops => _game.upgrades.shops;
  List<UpgradeShop> get lockedUpgradeShops => _game.upgrades.lockedShops;
  int upgradeLevel(String id) => _game.upgrades.level(id);
  int maxedUpgrades(UpgradeShop shop) => _game.upgrades.maxedIn(shop);
  double get criticalCoinsChance => _game.criticalCoinsChance;
  double get criticalCoinsBonus => _game.criticalCoinsBonus;
  UpgradeQuote? upgradeQuote(String id, int quantity) =>
      _game.upgradeQuote(id, quantity);
  bool buyUpgrade(String id, int quantity, {required int expectedLevel}) =>
      !isLoading &&
      _act(
        () => _game.buyUpgrade(id, quantity, expectedLevel: expectedLevel),
        GameFeedbackKind.purchase,
        upgrade: true,
      );
  int get stageProgress => _game.stageProgress;
  int get stageRequired => _game.stageRequired;
  int? get nextMilestone => _game.nextMilestone;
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
  bool get canTap => !isLoading && !_saveBlocked && _game.canTap;
  List<PackDefinition> get packs => _game.catalog.packs;
  List<CardDefinition> get ownedCards =>
      cards.where((card) => ownedCount(card.id) > 0).toList(growable: false);
  int get ownedCardTotal => _game.ownedCardTotal;

  /// At most two actual unsold copies, including duplicate card definitions.
  /// Latest rewards are preferred only while those cards remain in inventory.
  List<CardDefinition> get tableStackCards {
    final used = <String, int>{};
    final preview = <CardDefinition>[];
    Iterable<CardDefinition> candidates() sync* {
      yield* lastRewards;
      yield* ownedCards;
    }

    for (final card in candidates()) {
      while (ownedCount(card.id) > (used[card.id] ?? 0) && preview.length < 2) {
        preview.add(card);
        used[card.id] = (used[card.id] ?? 0) + 1;
      }
      if (preview.length == 2) break;
    }
    return preview;
  }

  int get saleTotal => _game.saleTotal;
  int ownedCount(String cardId) => _game.ownedCount(cardId);
  int cardSaleValue(CardDefinition card) => _game.cardSaleValue(card);
  bool canBuy(String packId) => !isLoading && _game.canBuy(packId);

  // Retired purchase entrypoint remains a no-op for legacy callers.
  bool buyPack(String packId) => false;

  bool sellOne(String cardId) {
    if (isLoading) return false;
    final result = _act(() => _game.sellOne(cardId), GameFeedbackKind.sale);
    return result;
  }

  bool sellAll() {
    if (isLoading) return false;
    final result = _act(_game.sellAll, GameFeedbackKind.sale);
    return result;
  }

  void tapPack({({double x, double y})? position}) {
    if (canTap) {
      _act(
        _game.tap,
        GameFeedbackKind.manual,
        progressAction: true,
        tapPosition: position,
      );
    }
  }

  bool _notifyIfChanged(bool changed, {bool immediate = true}) {
    if (changed) {
      _syncTicker();
      if (immediate) {
        unawaited(forceSave());
      } else {
        _debounceSave();
      }
      notifyListeners();
    }
    return changed;
  }
}
