import 'dart:typed_data';

class CardRarity {
  const CardRarity(this.id, this.name, this.color);
  final String id;
  final String name;
  final int color;
  static const common = CardRarity('common', 'Common', 0xFF69766A);
  static const defaults = [
    common,
    CardRarity('uncommon', 'Uncommon', 0xFF36815C),
    CardRarity('rare', 'Rare', 0xFF3778BD),
    CardRarity('epic', 'Epic', 0xFFB05286),
    CardRarity('legendary', 'Legendary', 0xFFB47C20),
  ];
}

class CardDefinition {
  const CardDefinition({
    required this.id,
    required this.name,
    required this.description,
    required this.art,
    required this.saleValue,
    this.rarity = CardRarity.common,
    this.packIds = const [
      'beginner',
      'basic',
      'advanced',
      'premium',
      'legendary',
    ],
    this.assetPath,
    this.imageUri,
    this.imageBytes,
  }) : assert(saleValue >= 0);

  final String id;
  final String name;
  final String description;
  final CardArt art;
  final int saleValue;
  final CardRarity rarity;
  final List<String> packIds;
  final String? assetPath;
  final Uri? imageUri;
  final Uint8List? imageBytes;

  String get rarityLabel => rarity.name.toUpperCase();
}

enum CardArt { sprout, moon, ember }
