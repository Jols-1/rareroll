import 'package:flutter/material.dart';

import '../../../core/theme/game_tokens.dart';
import '../../../core/theme/rare_roll_theme.dart';
import '../models/card_definition.dart';
import '../view_models/pack_view_model.dart';
import 'widgets/archive_fittings.dart';
import 'widgets/card_artwork.dart';
import 'widgets/game_panel.dart';
import 'widgets/game_modal.dart';
import 'widgets/game_surface.dart';
import 'widgets/visible_game_builder.dart';
import 'widgets/game_scene.dart';

class CollectionScreen extends StatefulWidget {
  const CollectionScreen({
    super.key,
    required this.viewModel,
    this.embedded = false,
  });
  final PackViewModel viewModel;
  final bool embedded;
  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  String filter = 'All';
  bool _matches(CardDefinition c) =>
      filter == 'All' ||
      (filter == 'Owned'
          ? widget.viewModel.ownedCount(c.id) > 0
          : widget.viewModel.isDiscovered(c.id));
  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final body = SafeArea(
      top: !widget.embedded,
      child: VisibleGameBuilder(
        listenable: vm,
        // Quantity/value changes update only the relevant slot and summary. A
        // filtered grid changes membership only when a card enters/leaves it.
        select: () => (
          vm.cards,
          filter == 'All'
              ? ''
              : vm.cards.where(_matches).map((c) => c.id).join('\u0000'),
        ),
        builder: (context) {
          final cards = vm.cards.where(_matches).toList(growable: false);
          return CustomScrollView(
            key: const PageStorageKey('collection-album'),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const ArchiveHeading(),
                      VisibleGameBuilder(
                        listenable: vm,
                        select: () => (
                          vm.discoveredCount,
                          vm.ownedCardTotal,
                          vm.saleTotal,
                        ),
                        builder: (context) => ArchiveSurface(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${vm.discoveredCount} / ${vm.cards.length} discovered',
                                      style: GameTokens.action.copyWith(
                                        color: GameTokens.paper,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${vm.ownedCardTotal} owned',
                                    style: const TextStyle(
                                      color: GameTokens.quiet,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 9),
                              LinearProgressIndicator(
                                value: vm.cards.isEmpty
                                    ? 0
                                    : vm.discoveredCount / vm.cards.length,
                                minHeight: 6,
                                color: const Color(0xFFB9B5F0),
                                backgroundColor: GameTokens.outline,
                                semanticsLabel:
                                    'Collection discoveries: ${vm.discoveredCount} of ${vm.cards.length} cards',
                              ),
                              const SizedBox(height: 9),
                              const Text(
                                'Discoveries stay after selling.',
                                style: TextStyle(
                                  color: GameTokens.quiet,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                height: 48,
                                child: GameButton(
                                  buttonKey: const ValueKey(
                                    'collection-sell-all',
                                  ),
                                  color: GameTokens.information,
                                  onPressed: vm.ownedCardTotal == 0
                                      ? null
                                      : vm.sellAll,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'Sell All \u00b7 ${vm.saleTotal} coins',
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          for (final value in ['All', 'Owned', 'Discovered'])
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                child: Semantics(
                                  selected: filter == value,
                                  child: SizedBox(
                                    height: 48,
                                    child: GameButton(
                                      color: filter == value
                                          ? GameTokens.paper
                                          : GameTokens.information,
                                      onPressed: () =>
                                          setState(() => filter = value),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          value,
                                          style: GameTokens.action.copyWith(
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (cards.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: ArchiveSurface(
                            child: Text(
                              'No cards here yet. Open a pack to begin your collection.',
                              style: TextStyle(color: GameTokens.quiet),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final scale =
                        MediaQuery.textScalerOf(context).scale(14) / 14;
                    final columns =
                        scale > 1.3 || constraints.crossAxisExtent < 280
                        ? 1
                        : 2;
                    return SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisExtent: scale > 1.3 ? 300 + scale * 95 : 270,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 12,
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final card = cards[index];
                        return _AlbumSlot(
                          key: ValueKey('collection-${card.id}'),
                          card: card,
                          viewModel: vm,
                          onInspect: () => _details(context, card),
                        );
                      }, childCount: cards.length),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(
        title: const Text('COLLECTION', style: RareRollTheme.heading),
      ),
      body: GameScene(location: GameLocation.archive, child: body),
    );
  }

  Future<void> _details(BuildContext context, CardDefinition card) {
    final artwork = RepaintBoundary(child: CardArtwork(card: card, size: 166));
    return showGameSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: .9,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: VisibleGameBuilder(
              listenable: widget.viewModel,
              select: () => (
                widget.viewModel.ownedCount(card.id),
                widget.viewModel.cardSaleValue(card),
                widget.viewModel.packs,
              ),
              builder: (context) {
                final vm = widget.viewModel;
                final count = vm.ownedCount(card.id);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'ARCHIVE / CARD RECORD',
                            style: GameTokens.eyebrow,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close card',
                          onPressed: () => dismissGameModal(context),
                          icon: const Icon(
                            Icons.close,
                            color: GameTokens.paper,
                          ),
                        ),
                      ],
                    ),
                    Center(
                      child: SizedBox(
                        width: 220,
                        child: ArchiveSurface(
                          child: Column(
                            children: [
                              Text(
                                card.rarityLabel,
                                style: GameTokens.eyebrow.copyWith(
                                  color: GameTokens.paper,
                                ),
                              ),
                              const SizedBox(height: 12),
                              artwork,
                              const SizedBox(height: 12),
                              Text(
                                card.name,
                                textAlign: TextAlign.center,
                                style: GameTokens.title.copyWith(fontSize: 24),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      card.description,
                      style: const TextStyle(color: GameTokens.paper),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Owned: $count \u00b7 Sale: ${vm.cardSaleValue(card)} coins',
                      key: const ValueKey('collection-card-facts'),
                      style: GameTokens.action.copyWith(color: GameTokens.gold),
                    ),
                    const SizedBox(height: 10),
                    const Text('FOUND IN', style: GameTokens.eyebrow),
                    const SizedBox(height: 5),
                    Text(
                      vm.packs
                          .where((p) => card.packIds.contains(p.id))
                          .map((p) => p.name)
                          .join(' \u00b7 '),
                      style: const TextStyle(
                        color: GameTokens.quiet,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 52,
                      child: GameButton(
                        buttonKey: ValueKey('collection-sell-${card.id}'),
                        onPressed: count > 0 ? () => vm.sellOne(card.id) : null,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: GameCoinMark(),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Sell one \u00b7 +${vm.cardSaleValue(card)} coins',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      count == 0 ? 'Filed in your archive. No copies owned.' : 'This discovery stays in your collection even after the last copy is sold.',
                      style: const TextStyle(
                        color: GameTokens.quiet,
                        fontSize: 12,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _AlbumSlot extends StatelessWidget {
  const _AlbumSlot({
    super.key,
    required this.card,
    required this.viewModel,
    required this.onInspect,
  });
  final CardDefinition card;
  final PackViewModel viewModel;
  final VoidCallback onInspect;
  @override
  Widget build(BuildContext context) {
    // Stable artwork child is reused when only this slot's quantity changes.
    final artwork = RepaintBoundary(child: CardArtwork(card: card, size: 94));
    return VisibleGameBuilder(
      listenable: viewModel,
      select: () => (
        viewModel.isDiscovered(card.id),
        viewModel.ownedCount(card.id),
        viewModel.cardSaleValue(card),
      ),
      builder: (context) {
        final found = viewModel.isDiscovered(card.id),
            owned = viewModel.ownedCount(card.id);
        return Semantics(
          label: found
              ? '${card.name}, ${card.rarity.name}, $owned owned'
              : 'Undiscovered card',
          button: found,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: found ? onInspect : null,
              child: Ink(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: found ? GameTokens.paper : const Color(0xFF35323F),
                  border: Border.all(
                    color: found
                        ? Color(card.rarity.color)
                        : const Color(0xFF776882),
                    width: 3,
                  ),
                  boxShadow: const [GameTokens.shadow],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      found ? card.rarityLabel : 'UNFOUND',
                      style: TextStyle(
                        color: found ? GameTokens.outline : GameTokens.quiet,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: found
                              ? GameTokens.woodDark.withValues(alpha: .12)
                              : GameTokens.outline,
                          border: Border.all(
                            color: found
                                ? Color(card.rarity.color)
                                : GameTokens.unavailable,
                          ),
                        ),
                        child: found
                            ? artwork
                            : const Text(
                                '?',
                                style: TextStyle(
                                  fontFamily: GameTokens.displayFont,
                                  fontSize: 54,
                                  color: GameTokens.unavailable,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      found ? card.name : 'Undiscovered',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GameTokens.action.copyWith(
                        fontSize: 17,
                        color: found ? GameTokens.outline : GameTokens.paper,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      found
                          ? (owned > 0
                                ? '\u00d7$owned owned'
                                : 'Filed \u00b7 0 owned')
                          : 'Find in a pack',
                      style: TextStyle(
                        color: found ? GameTokens.woodDark : GameTokens.quiet,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (found) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${viewModel.cardSaleValue(card)} coins / copy',
                        style: const TextStyle(
                          color: GameTokens.woodDark,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${card.packIds.length} pack${card.packIds.length == 1 ? '' : 's'}',
                        style: const TextStyle(
                          color: GameTokens.woodDark,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
