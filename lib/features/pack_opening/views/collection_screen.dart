import 'package:flutter/material.dart';

import '../view_models/pack_view_model.dart';
import 'widgets/card_artwork.dart';

class CollectionScreen extends StatefulWidget {
  const CollectionScreen({
    super.key,
    required this.viewModel,
    this.embedded = false,
  });
  final PackViewModel viewModel;

  /// When true the screen skips its own Scaffold/AppBar so it can be
  /// embedded inside a parent tab layout.
  final bool embedded;

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  String filter = 'All';

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;

    final body = SafeArea(
      top: !widget.embedded,
      child: ListenableBuilder(
        listenable: vm,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${vm.discoveredCount} / ${vm.cards.length} discovered',
                  ),
                  Text('${vm.coins} coins'),
                  const Text(
                    'Discoveries stay after selling. Progress is saved automatically.',
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final value in ['All', 'Owned', 'Discovered'])
                        ChoiceChip(
                          label: Text(value),
                          selected: filter == value,
                          onSelected: (_) =>
                              setState(() => filter = value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed:
                        vm.ownedCards.isEmpty ? null : vm.sellAll,
                    child:
                        Text('Sell All • ${vm.saleTotal} coins'),
                  ),
                  const SizedBox(height: 8),
                  for (final card in vm.cards.where((c) =>
                      filter == 'All' ||
                      (filter == 'Owned'
                          ? vm.ownedCount(c.id) > 0
                          : vm.isDiscovered(c.id))))
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (vm.isDiscovered(card.id)) ...[
                              CardArtwork(card: card),
                              Text(
                                card.name,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                card.rarityLabel,
                                style: TextStyle(
                                  color: Color(card.rarity.color),
                                ),
                              ),
                              Text(
                                'Owned: ${vm.ownedCount(card.id)} • Sale: ${vm.cardSaleValue(card)} coins',
                              ),
                              if (vm.ownedCount(card.id) > 0)
                                TextButton(
                                  onPressed: () =>
                                      vm.sellOne(card.id),
                                  child: const Text('Sell one'),
                                ),
                            ] else ...[
                              const Icon(
                                Icons.help_outline,
                                size: 64,
                              ),
                              const Text('Undiscovered'),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.embedded) return body;

    return Scaffold(
      appBar: AppBar(title: const Text('COLLECTION')),
      body: body,
    );
  }
}
