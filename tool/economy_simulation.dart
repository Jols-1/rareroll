// Console output is the report produced by this developer tool.
// ignore_for_file: avoid_print

import 'dart:math';

import 'package:rareroll/features/pack_opening/models/game_catalog.dart';
import 'package:rareroll/features/pack_opening/models/pack_definition.dart';
import 'package:rareroll/features/pack_opening/services/card_generator.dart';

/// Ordinary-card proceeds before Helper bonuses, using the actual draw engine.
double expectedProceeds(GameCatalog catalog, PackDefinition pack) {
  var perCard = 0.0;
  for (final entry in pack.odds.entries.where((entry) => entry.value > 0)) {
    final pool = catalog.cards.where(
      (card) => card.rarity.id == entry.key && card.packIds.contains(pack.id),
    );
    final average =
        pool.fold(0, (sum, card) => sum + card.saleValue) / pool.length;
    perCard += entry.value / 100 * average;
  }
  return perCard * (pack.minCards + pack.maxCards) / 2;
}

void main() {
  const samples = 100000;
  final catalog = GameCatalog.starter();
  final generator = CardGenerator(random: Random(20261201));
  print('Bundled economy: $samples openings per tier; seed 20261201.');
  print('Tier | Price | Expected sale | Simulated sale | Loss rate | Net/tap');
  for (final pack in catalog.packs) {
    var total = 0;
    var losses = 0;
    for (var i = 0; i < samples; i++) {
      var sale = 0;
      final count = generator.cardCount(pack);
      for (var slot = 0; slot < count; slot++) {
        sale += generator.draw(pack, catalog.cards).saleValue;
      }
      total += sale;
      if (sale < pack.price) losses++;
    }
    final expected = expectedProceeds(catalog, pack);
    print(
      '${pack.id} | ${pack.price} | ${expected.toStringAsFixed(2)} | '
      '${(total / samples).toStringAsFixed(2)} | '
      '${(losses / samples * 100).toStringAsFixed(1)}% | '
      '${((expected - pack.price) / pack.tapsRequired).toStringAsFixed(2)}',
    );
  }
}
