/// Pack opening and spawning rules, including hidden legacy V1 price metadata.
class PackDefinition {
  const PackDefinition({
    required this.id,
    required this.name,
    required this.price,
    required this.minCards,
    required this.maxCards,
    required this.tapsRequired,
    required this.rarityHint,
    this.available = true,
    this.coinMultiplier = 1,
    this.spawnEnabled = true,
    this.configuredSpawnWeight,
    this.odds = const {
      'common': 84,
      'uncommon': 14,
      'rare': 2,
      'epic': 0,
      'legendary': 0,
    },
  }) : assert(price > 0),
       assert(minCards > 0 && maxCards >= minCards),
       assert(tapsRequired > 0);

  final double coinMultiplier;
  final String id;
  final String name;
  final int price;
  final int minCards;
  final int maxCards;
  final int tapsRequired;
  final String rarityHint;
  final bool available;
  final bool spawnEnabled;
  final double? configuredSpawnWeight;
  static const defaultSpawnWeights = <String, double>{
    'beginner': 60,
    'basic': 25,
    'advanced': 10,
    'premium': 4,
    'legendary': 1,
  };
  double get spawnWeight =>
      configuredSpawnWeight ?? defaultSpawnWeights[id] ?? 1;
  final Map<String, double> odds;

  String get cardCountLabel => minCards == maxCards
      ? '$minCards ${minCards == 1 ? 'card' : 'cards'}'
      : '$minCards–$maxCards cards';
}

abstract final class PackCatalog {
  static const startingCoins = 30;
  static const beginner = PackDefinition(
    id: 'beginner',
    name: 'Beginner Pack',
    price: 10,
    minCards: 1,
    maxCards: 1,
    tapsRequired: 10,
    rarityHint: 'A safe start. One card, with a chance of a rare find.',
    available: true,
  );

  static const packs = [
    beginner,
    PackDefinition(
      id: 'basic',
      name: 'Basic Pack',
      price: 32,
      minCards: 1,
      maxCards: 2,
      tapsRequired: 18,
      rarityHint: 'A chance at a second card.',
      odds: {
        'common': 70,
        'uncommon': 23,
        'rare': 6,
        'epic': 0.9,
        'legendary': 0.1,
      },
    ),
    PackDefinition(
      id: 'advanced',
      name: 'Advanced Pack',
      price: 100,
      minCards: 2,
      maxCards: 3,
      tapsRequired: 30,
      rarityHint: 'More cards and stronger rarity chances.',
      odds: {
        'common': 55,
        'uncommon': 31,
        'rare': 11,
        'epic': 2.7,
        'legendary': 0.3,
      },
    ),
    PackDefinition(
      id: 'premium',
      name: 'Premium Pack',
      price: 275,
      minCards: 3,
      maxCards: 4,
      tapsRequired: 50,
      rarityHint: 'A bigger opening, with rarer discoveries.',
      odds: {
        'common': 40,
        'uncommon': 36,
        'rare': 17,
        'epic': 6,
        'legendary': 1,
      },
    ),
    PackDefinition(
      id: 'legendary',
      name: 'Legendary Pack',
      price: 750,
      minCards: 4,
      maxCards: 5,
      tapsRequired: 80,
      rarityHint: 'Best rarity chances. Legendary cards are not guaranteed.',
      odds: {
        'common': 25,
        'uncommon': 35,
        'rare': 25,
        'epic': 12,
        'legendary': 3,
      },
    ),
  ];

  static PackDefinition? find(String id) {
    for (final pack in packs) {
      if (pack.id == id) return pack;
    }
    return null;
  }
}
