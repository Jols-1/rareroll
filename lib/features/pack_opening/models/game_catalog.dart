import '../services/card_generator.dart';
import 'card_definition.dart';
import 'pack_definition.dart';

class GameCatalog {
  GameCatalog({required this.version, required this.startingCoins, required List<CardRarity> rarities, required List<PackDefinition> packs, required List<CardDefinition> cards})
      : rarities = List.unmodifiable(rarities), packs = List.unmodifiable(packs), cards = List.unmodifiable(cards) {
    _validate();
  }

  factory GameCatalog.starter() => GameCatalog(version: 0, startingCoins: PackCatalog.startingCoins, rarities: CardRarity.defaults, packs: PackCatalog.packs, cards: CardGenerator.cards);

  final int version;
  final int startingCoins;
  final List<CardRarity> rarities;
  final List<PackDefinition> packs;
  final List<CardDefinition> cards;

  PackDefinition? pack(String id) => packs.where((p) => p.id == id).firstOrNull;
  CardDefinition? card(String id) => cards.where((c) => c.id == id).firstOrNull;

  factory GameCatalog.fromJson(Map<String, dynamic> response, Uri endpoint) {
    final data = _object(response['catalog']);
    if (data['schemaVersion'] != 1) throw const FormatException('Unsupported catalog schema.');
    final rarities = _objects(data['rarities']).map((r) {
      final color = _text(r['color']);
      if (!RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(color)) throw const FormatException('Invalid rarity color.');
      return CardRarity(_id(r['id']), _text(r['name']), 0xFF000000 | int.parse(color.substring(1), radix: 16));
    }).toList();
    final packs = _objects(data['packs']).map((p) {
      final rawOdds = _object(p['odds']);
      final odds = <String, double>{};
      for (final entry in rawOdds.entries) {
        final value = entry.value;
        if (value is! num || !value.isFinite || value < 0 || value > 100) throw const FormatException('Invalid rarity probability.');
        odds[entry.key] = value.toDouble();
      }
      return PackDefinition(id: _id(p['id']), name: _text(p['name']), price: _integer(p['price'], min: 1), minCards: _integer(p['minCards'], min: 1, max: 100), maxCards: _integer(p['maxCards'], min: 1, max: 100), tapsRequired: _integer(p['tapsRequired'], min: 1, max: 1000000), rarityHint: 'Published pack • View odds for the full rarity breakdown.', odds: Map.unmodifiable(odds));
    }).toList();
    const stock = ['sprout', 'moon', 'ember', 'grove', 'compass', 'crown', 'sun'];
    final cards = <CardDefinition>[];
    for (final c in _objects(data['cards'])) {
      if (c['enabled'] is! bool) throw const FormatException('Invalid card status.');
      if (c['enabled'] == false) continue;
      final rarity = rarities.where((r) => r.id == c['rarity']).firstOrNull;
      if (rarity == null) throw const FormatException('Unknown card rarity.');
      final rawPacks = c['packs'];
      if (rawPacks is! List) throw const FormatException('Missing card pools.');
      final art = _text(c['art']);
      final stockName = stock.where((name) => art == '/assets/$name.svg').firstOrNull;
      final image = endpoint.resolve(art);
      if (!['http', 'https'].contains(image.scheme) || image.origin != endpoint.origin || image.userInfo.isNotEmpty || image.hasFragment) throw const FormatException('Artwork must come from the catalog server.');
      if (stockName == null && !RegExp(r'^/art\.php\?id=[a-f0-9]{32}\.(png|jpg|webp)$').hasMatch(art)) throw const FormatException('Unsupported card artwork.');
      cards.add(CardDefinition(id: _id(c['id']), name: _text(c['name']), description: _text(c['description'], allowEmpty: true, max: 1000), art: CardArt.sprout, saleValue: _integer(c['saleValue']), rarity: rarity, packIds: List.unmodifiable(rawPacks.map(_id)), assetPath: stockName == null ? null : 'assets/cards/$stockName.svg', imageUri: stockName == null ? image : null));
    }
    return GameCatalog(version: _integer(response['version'], min: 1), startingCoins: _integer(data['startingCoins']), rarities: rarities, packs: packs, cards: cards);
  }

  void _validate() {
    if (startingCoins < 0 || startingCoins > 1000000000 || version < 0 || rarities.isEmpty || rarities.length > 20 || packs.isEmpty || packs.length > 100 || cards.isEmpty || cards.length > 2000) throw const FormatException('Invalid catalog size or starting balance.');
    final rarityIds = rarities.map((r) => r.id).toSet();
    final packIds = packs.map((p) => p.id).toSet();
    if (rarityIds.length != rarities.length || packIds.length != packs.length || cards.map((c) => c.id).toSet().length != cards.length) throw const FormatException('Duplicate catalog IDs.');
    for (final card in cards) {
      if (!rarityIds.contains(card.rarity.id) || card.packIds.any((id) => !packIds.contains(id)) || card.saleValue < 0) throw const FormatException('Invalid card definition.');
    }
    for (final pack in packs) {
      if (pack.price <= 0 || pack.minCards < 1 || pack.maxCards > 100 || pack.maxCards < pack.minCards || pack.tapsRequired <= 0 || pack.odds.length != rarityIds.length || pack.odds.keys.any((id) => !rarityIds.contains(id)) || pack.odds.values.any((n) => !n.isFinite || n < 0 || n > 100) || (pack.odds.values.fold(0.0, (a, b) => a + b) - 100).abs() > 0.00001) throw const FormatException('Invalid pack values or odds.');
      for (final rarity in pack.odds.entries.where((entry) => entry.value > 0)) {
        final pool = cards.where((c) => c.rarity.id == rarity.key && c.packIds.contains(pack.id));
        if (pool.isEmpty) throw const FormatException('Positive rarity odds need an eligible card.');
        if (pack.id == 'beginner' && pool.any((c) => c.saleValue < pack.price)) throw const FormatException('Beginner cards must cover the pack price.');
      }
    }
    final beginner = pack('beginner');
    if (beginner == null || beginner.minCards != 1 || beginner.maxCards != 1 || startingCoins < beginner.price) throw const FormatException('A new player needs an affordable single-card Beginner Pack.');
  }

  static Map<String, dynamic> _object(Object? value) {
    if (value is! Map<String, dynamic>) throw const FormatException('Expected an object.');
    return value;
  }
  static List<Map<String, dynamic>> _objects(Object? value) {
    if (value is! List) throw const FormatException('Expected a list.');
    return value.map(_object).toList();
  }
  static String _text(Object? value, {bool allowEmpty = false, int max = 100}) {
    if (value is! String || (!allowEmpty && value.trim().isEmpty) || value.length > max) throw const FormatException('Invalid catalog text.');
    return value;
  }
  static String _id(Object? value) {
    final id = _text(value);
    if (!RegExp(r'^[a-z][a-z0-9_]{0,63}$').hasMatch(id)) throw const FormatException('Invalid catalog ID.');
    return id;
  }
  static int _integer(Object? value, {int min = 0, int max = 1000000000}) {
    if (value is! int || value < min || value > max) throw const FormatException('Invalid catalog number.');
    return value;
  }
}
