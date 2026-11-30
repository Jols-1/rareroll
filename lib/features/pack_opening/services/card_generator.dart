import 'dart:math';

import '../models/card_definition.dart';
import '../models/pack_definition.dart';

class CardGenerator {
  CardGenerator({Random? random}) : _random = random ?? Random();

  final Random _random;
  Random get random => _random;

  static const cards = [
    CardDefinition(
      id: 'pocket_sprout',
      name: 'Pocket Sprout',
      description: 'A tiny start. A stubborn little spark of life.',
      art: CardArt.sprout,
      saleValue: 12,
      assetPath: 'assets/cards/sprout.svg',
    ),
    CardDefinition(
      id: 'moon_fragment',
      name: 'Moon Fragment',
      description: 'A piece of midnight, small enough to keep.',
      art: CardArt.moon,
      saleValue: 14,
      assetPath: 'assets/cards/moon.svg',
    ),
    CardDefinition(
      id: 'sleepy_ember',
      name: 'Sleepy Ember',
      description: 'Still warm from a long-forgotten campfire.',
      art: CardArt.ember,
      saleValue: 16,
      assetPath: 'assets/cards/ember.svg',
    ),
    CardDefinition(id: 'moss_guardian', name: 'Moss Guardian', description: 'The quiet keeper of a forgotten grove.', art: CardArt.sprout, saleValue: 30, rarity: CardRarity('uncommon', 'Uncommon', 0xFF36815C), assetPath: 'assets/cards/grove.svg'),
    CardDefinition(id: 'tidal_compass', name: 'Tidal Compass', description: 'Always points toward an undiscovered shore.', art: CardArt.moon, saleValue: 120, rarity: CardRarity('rare', 'Rare', 0xFF3778BD), assetPath: 'assets/cards/compass.svg'),
    CardDefinition(id: 'sunken_crown', name: 'Sunken Crown', description: 'A kingdom remembered by the tide.', art: CardArt.moon, saleValue: 600, rarity: CardRarity('epic', 'Epic', 0xFFB05286), assetPath: 'assets/cards/crown.svg'),
    CardDefinition(id: 'solar_relic', name: 'Solar Relic', description: 'A little daylight from another world.', art: CardArt.ember, saleValue: 3000, rarity: CardRarity('legendary', 'Legendary', 0xFFB47C20), assetPath: 'assets/cards/sun.svg'),
  ];

  int cardCount(PackDefinition pack) => pack.minCards + _random.nextInt(pack.maxCards - pack.minCards + 1);

  CardDefinition draw([PackDefinition pack = PackCatalog.beginner, List<CardDefinition> pool = cards]) {
    final roll = _random.nextDouble() * pack.odds.values.fold(0.0, (a, b) => a + b);
    var cumulative = 0.0;
    final positive = pack.odds.entries.where((entry) => entry.value > 0).toList();
    if (positive.isEmpty) throw StateError('Pack has no rarity chances.');
    var rarity = positive.last.key;
    for (final entry in positive) {
      cumulative += entry.value;
      if (roll < cumulative) { rarity = entry.key; break; }
    }
    final eligible = pool.where((card) => card.rarity.id == rarity && card.packIds.contains(pack.id)).toList();
    if (eligible.isEmpty) throw StateError('Rarity has no eligible cards.');
    return eligible[_random.nextInt(eligible.length)];
  }
}
