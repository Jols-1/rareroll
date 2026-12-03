import 'dart:convert';

import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/models/pack_definition.dart';
import 'package:rareroll/features/pack_opening/models/game_catalog.dart';

// Explicit funds for tests that need to purchase upgrades or higher pack tiers.
GameCatalog testCatalog([int coins = 30]) {
  final stock = GameCatalog.starter();
  return GameCatalog(
    version: stock.version,
    startingCoins: coins,
    rarities: stock.rarities,
    packs: [
      for (final p in stock.packs)
        PackDefinition(
          id: p.id,
          name: p.name,
          price: p.price,
          minCards: p.minCards,
          maxCards: p.maxCards,
          tapsRequired: p.tapsRequired,
          rarityHint: p.rarityHint,
          odds: p.odds,
          configuredSpawnWeight: p.id == 'beginner' ? 1 : 0,
        ),
    ],
    cards: stock.cards,
  );
}

// Restore a deterministic active-pack fixture; never simulates a new purchase.
void stagePack(PackGame game, String id, {int progress = 0}) {
  game.loadFromJson(
    game.toJson()
      ..['activePack'] = {'packId': id, 'progress': progress}
      ..['purchaseQueue'] = <Object>[],
  );
}

GameCatalog spawnCatalog({
  Map<String, double>? weights,
  Set<String> disabled = const {},
}) {
  final data = jsonDecode(jsonEncode(GameCatalog.starter().toJson()));
  for (final p in (data['packs'] as List).cast<Map<String, dynamic>>()) {
    p['spawnEnabled'] = !disabled.contains(p['id']);
    p['spawnWeight'] = weights?[p['id']] ?? (weights == null ? 1.0 : 0.0);
  }
  return GameCatalog.fromJson({
    'version': 1,
    'catalog': data,
  }, Uri.parse('https://example.test/catalog.php'));
}

void completeModel(PackGame game) {
  final count = game.tapsRemaining;
  for (var i = 0; i < count; i++) {
    game.tap();
  }
}
