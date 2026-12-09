import '../services/card_generator.dart';
import 'card_definition.dart';
import 'pack_definition.dart';
import 'stage_config.dart';
import 'upgrade_catalog.dart';
import 'prestige_config.dart';
import 'world_config.dart';

class GameCatalog {
  GameCatalog({
    required this.version,
    required this.startingCoins,
    required List<CardRarity> rarities,
    required List<PackDefinition> packs,
    required List<CardDefinition> cards,
    this.stageConfig,
    this.upgradeConfig,
    this.prestigeConfig,
    this.worldConfig,
  }) : rarities = List.unmodifiable(rarities),
       packs = List.unmodifiable(packs),
       cards = List.unmodifiable(cards) {
    _validate();
  }

  factory GameCatalog.starter() => GameCatalog(
    version: 0,
    startingCoins: PackCatalog.startingCoins,
    rarities: CardRarity.defaults,
    packs: PackCatalog.packs,
    cards: CardGenerator.cards,
  );

  final StageConfig? stageConfig;
  final UpgradeCatalog? upgradeConfig;
  final PrestigeConfig? prestigeConfig;
  final WorldConfig? worldConfig;
  late final WorldConfig worlds =
      worldConfig ??
      WorldConfig.fromJson(
        WorldConfig.defaults(packs),
        packs,
        stages,
        Uri.parse('https://local.invalid/'),
      );
  PrestigeConfig get prestige => prestigeConfig ?? const PrestigeConfig();
  late final UpgradeCatalog upgrades =
      upgradeConfig ?? UpgradeCatalog.defaults();
  late final StageConfig stages =
      stageConfig ??
      StageConfig.fallback(packs, cards.map((c) => c.id).toSet());
  final int version;
  final int startingCoins;
  final List<CardRarity> rarities;
  final List<PackDefinition> packs;
  final List<CardDefinition> cards;
  late final Map<String, PackDefinition> _packsById = {
    for (final pack in packs) pack.id: pack,
  };
  late final Map<String, CardDefinition> _cardsById = {
    for (final card in cards) card.id: card,
  };

  PackDefinition? pack(String id) => _packsById[id];
  CardDefinition? card(String id) => _cardsById[id];

  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    if (stageConfig != null) 'stages': stageConfig!.toJson(),
    if (upgradeConfig != null) 'upgrades': upgradeConfig!.toJson(),
    if (prestigeConfig != null) 'prestige': prestigeConfig!.toJson(),
    if (worldConfig != null) 'worlds': worldConfig!.toJson(),
    'startingCoins': startingCoins,
    'rarities': [
      for (final r in rarities)
        {
          'id': r.id,
          'name': r.name,
          'color': '#${(r.color & 0xffffff).toRadixString(16).padLeft(6, '0')}',
        },
    ],
    'packs': [
      for (final p in packs)
        {
          'id': p.id,
          'name': p.name,
          'price': p.price,
          'minCards': p.minCards,
          'maxCards': p.maxCards,
          'tapsRequired': p.tapsRequired,
          'odds': p.odds,
          if (!p.spawnEnabled) 'spawnEnabled': false,
          if (p.configuredSpawnWeight != null) 'spawnWeight': p.spawnWeight,
        },
    ],
    'cards': [
      for (final c in cards)
        {
          'id': c.id,
          'name': c.name,
          'description': c.description,
          'rarity': c.rarity.id,
          'saleValue': c.saleValue,
          'art':
              c.assetPath?.replaceFirst('assets/cards/', '/assets/') ??
              '${c.imageUri!.path}?${c.imageUri!.query}',
          'packs': c.packIds,
          'enabled': true,
        },
    ],
  };

  factory GameCatalog.fromJson(Map<String, dynamic> response, Uri endpoint) {
    final data = _object(response['catalog']);
    if (data['schemaVersion'] != 1) {
      throw const FormatException('Unsupported catalog schema.');
    }
    final rarities = _objects(data['rarities']).map((r) {
      final color = _text(r['color']);
      if (!RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(color)) {
        throw const FormatException('Invalid rarity color.');
      }
      return CardRarity(
        _id(r['id']),
        _text(r['name']),
        0xFF000000 | int.parse(color.substring(1), radix: 16),
      );
    }).toList();
    final packs = _objects(data['packs']).map((p) {
      final rawOdds = _object(p['odds']);
      final odds = <String, double>{};
      for (final entry in rawOdds.entries) {
        final value = entry.value;
        if (value is! num || !value.isFinite || value < 0 || value > 100) {
          throw const FormatException('Invalid rarity probability.');
        }
        odds[entry.key] = value.toDouble();
      }
      return PackDefinition(
        id: _id(p['id']),
        name: _text(p['name']),
        price: _integer(p['price'], min: 1),
        minCards: _integer(p['minCards'], min: 1, max: 100),
        maxCards: _integer(p['maxCards'], min: 1, max: 100),
        tapsRequired: _integer(p['tapsRequired'], min: 1, max: 1000000),
        rarityHint: 'Published pack • View odds for the full rarity breakdown.',
        odds: Map.unmodifiable(odds),
        spawnEnabled: p.containsKey('spawnEnabled')
            ? _boolean(p['spawnEnabled'])
            : true,
        configuredSpawnWeight: p.containsKey('spawnWeight')
            ? _weight(p['spawnWeight'])
            : null,
      );
    }).toList();
    const stock = [
      'sprout',
      'moon',
      'ember',
      'grove',
      'compass',
      'crown',
      'sun',
    ];
    final cards = <CardDefinition>[];
    for (final c in _objects(data['cards'])) {
      if (c['enabled'] is! bool) {
        throw const FormatException('Invalid card status.');
      }
      if (c['enabled'] == false) continue;
      final rarity = rarities.where((r) => r.id == c['rarity']).firstOrNull;
      if (rarity == null) throw const FormatException('Unknown card rarity.');
      final rawPacks = c['packs'];
      if (rawPacks is! List) throw const FormatException('Missing card pools.');
      final art = _text(c['art']);
      final stockName = stock
          .where((name) => art == '/assets/$name.svg')
          .firstOrNull;
      final image = endpoint.resolve(art);
      if (!['http', 'https'].contains(image.scheme) ||
          image.origin != endpoint.origin ||
          image.userInfo.isNotEmpty ||
          image.hasFragment) {
        throw const FormatException(
          'Artwork must come from the catalog server.',
        );
      }
      if (stockName == null &&
          !RegExp(r'^/art\.php\?id=[a-f0-9]{32}\.(png|jpg|webp)$')
              .hasMatch(art)) {
        throw const FormatException('Unsupported card artwork.');
      }
      cards.add(
        CardDefinition(
          id: _id(c['id']),
          name: _text(c['name']),
          description: _text(c['description'], allowEmpty: true, max: 1000),
          art: CardArt.sprout,
          saleValue: _integer(c['saleValue']),
          rarity: rarity,
          packIds: List.unmodifiable(rawPacks.map(_id)),
          assetPath: stockName == null ? null : 'assets/cards/$stockName.svg',
          imageUri: stockName == null ? image : null,
        ),
      );
    }
    if (!packs.any((p) => p.spawnEnabled && p.spawnWeight > 0)) {
      throw const FormatException('The spawn pool must not be empty.');
    }
    final stages = data.containsKey('stages')
        ? StageConfig.fromJson(
            data['stages'],
            packs,
            cards.map((c) => c.id).toSet(),
          )
        : StageConfig.fallback(packs, cards.map((c) => c.id).toSet());
    return GameCatalog(
      worldConfig: data.containsKey('worlds')
          ? WorldConfig.fromJson(data['worlds'], packs, stages, endpoint)
          : null,
      version: _integer(response['version'], min: 1),
      startingCoins: _integer(data['startingCoins']),
      rarities: rarities,
      packs: packs,
      cards: cards,
      stageConfig: data.containsKey('stages')
          ? StageConfig.fromJson(
              data['stages'],
              packs,
              cards.map((c) => c.id).toSet(),
            )
          : null,
      upgradeConfig: data.containsKey('upgrades')
          ? UpgradeCatalog.fromJson(data['upgrades'])
          : null,
      prestigeConfig: data.containsKey('prestige')
          ? PrestigeConfig.fromJson(data['prestige'])
          : null,
    );
  }

  void _validate() {
    if (startingCoins < 0 ||
        startingCoins > 1000000000 ||
        version < 0 ||
        rarities.isEmpty ||
        rarities.length > 20 ||
        packs.isEmpty ||
        packs.length > 100 ||
        cards.isEmpty ||
        cards.length > 2000) {
      throw const FormatException('Invalid catalog size or starting balance.');
    }
    final rarityIds = rarities.map((r) => r.id).toSet();
    final packIds = packs.map((p) => p.id).toSet();
    if (rarityIds.length != rarities.length ||
        packIds.length != packs.length ||
        cards.map((c) => c.id).toSet().length != cards.length) {
      throw const FormatException('Duplicate catalog IDs.');
    }
    for (final card in cards) {
      if (!rarityIds.contains(card.rarity.id) ||
          card.packIds.any((id) => !packIds.contains(id)) ||
          card.saleValue < 0) {
        throw const FormatException('Invalid card definition.');
      }
    }
    if (!packs.any((p) => p.spawnEnabled && p.spawnWeight > 0)) {
      throw const FormatException('The spawn pool must not be empty.');
    }
    for (final pack in packs) {
      if (!pack.spawnWeight.isFinite ||
          pack.spawnWeight < 0 ||
          pack.spawnWeight > 1000000 ||
          pack.price <= 0 ||
          pack.minCards < 1 ||
          pack.maxCards > 100 ||
          pack.maxCards < pack.minCards ||
          pack.tapsRequired <= 0 ||
          pack.odds.length != rarityIds.length ||
          pack.odds.keys.any((id) => !rarityIds.contains(id)) ||
          pack.odds.values.any((n) => !n.isFinite || n < 0 || n > 100) ||
          (pack.odds.values.fold(0.0, (a, b) => a + b) - 100).abs() > 0.00001) {
        throw const FormatException('Invalid pack values or odds.');
      }
      for (final rarity in pack.odds.entries.where(
        (entry) => entry.value > 0,
      )) {
        final pool = cards.where(
          (c) => c.rarity.id == rarity.key && c.packIds.contains(pack.id),
        );
        if (pool.isEmpty) {
          throw const FormatException(
            'Positive rarity odds need an eligible card.',
          );
        }
        if (pack.id == 'beginner' &&
            pool.any((c) => c.saleValue < pack.price)) {
          throw const FormatException(
            'Beginner cards must cover the pack price.',
          );
        }
      }
    }
    // Force validation of default or configured stage pools before use.
    if (stageConfig != null) {
      StageConfig.fromJson(
        stageConfig!.toJson(),
        packs,
        cards.map((c) => c.id).toSet(),
      );
    }
    stages.at(1);
    final beginner = pack('beginner');
    if (beginner == null ||
        beginner.minCards != 1 ||
        beginner.maxCards != 1 ||
        startingCoins < beginner.price) {
      throw const FormatException(
        'A new player needs an affordable single-card Beginner Pack.',
      );
    }
  }

  static Map<String, dynamic> _object(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected an object.');
    }
    return value;
  }

  static List<Map<String, dynamic>> _objects(Object? value) {
    if (value is! List) throw const FormatException('Expected a list.');
    return value.map(_object).toList();
  }

  static String _text(Object? value, {bool allowEmpty = false, int max = 100}) {
    if (value is! String ||
        (!allowEmpty && value.trim().isEmpty) ||
        value.length > max) {
      throw const FormatException('Invalid catalog text.');
    }
    return value;
  }

  static String _id(Object? value) {
    final id = _text(value);
    if (!RegExp(r'^[a-z][a-z0-9_]{0,63}$').hasMatch(id)) {
      throw const FormatException('Invalid catalog ID.');
    }
    return id;
  }

  static bool _boolean(Object? value) {
    if (value is! bool) throw const FormatException('Invalid spawn status.');
    return value;
  }

  static double _weight(Object? value) {
    if (value is! num || !value.isFinite || value < 0 || value > 1000000) {
      throw const FormatException('Invalid spawn weight.');
    }
    return value.toDouble();
  }

  static int _integer(Object? value, {int min = 0, int max = 1000000000}) {
    if (value is! int || value < min || value > max) {
      throw const FormatException('Invalid catalog number.');
    }
    return value;
  }
}
