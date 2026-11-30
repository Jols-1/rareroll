import 'package:flutter/material.dart';
import '../../models/card_definition.dart';
import 'card_artwork.dart';

class CardReveal extends StatelessWidget {
  const CardReveal({super.key, required this.card, required this.packNumber, this.rewards = const []});
  final CardDefinition? card;
  final int packNumber;
  final List<CardDefinition> rewards;
  @override
  Widget build(BuildContext context) {
    final cards = rewards.isNotEmpty ? rewards : [?card];
    return Semantics(liveRegion: true, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(cards.isEmpty ? 'Your first find will appear here.' : 'Pack $packNumber opened — ${cards.length} card${cards.length == 1 ? '' : 's'}'),
      for (final reward in cards) Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardArtwork(card: reward),
        const SizedBox(height: 8),
        Text(reward.rarityLabel, style: TextStyle(color: Color(reward.rarity.color), fontWeight: FontWeight.bold)),
        Text(reward.name, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
        Text(reward.description),
        Text('Sale value: ${reward.saleValue} coins'),
      ]))),
    ]));
  }
}
