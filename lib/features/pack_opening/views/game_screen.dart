import 'package:flutter/material.dart';

import '../../../core/theme/rare_roll_theme.dart';
import '../view_models/pack_view_model.dart';
import 'collection_screen.dart';
import 'helpers_screen.dart';
import 'pack_shop_screen.dart';
import 'upgrades_screen.dart';
import 'widgets/card_reveal.dart';
import 'widgets/card_sales.dart';
import 'widgets/pack_button.dart';
import 'widgets/tap_bar.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.viewModel});
  final PackViewModel viewModel;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    widget.viewModel.startAutoTicker(this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('RAREROLL', style: RareRollTheme.heading),
        leading: IconButton(
          tooltip: 'Back to menu',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _GameTab(viewModel: widget.viewModel),
          PackShopScreen(viewModel: widget.viewModel, embedded: true),
          UpgradesScreen(viewModel: widget.viewModel, embedded: true),
          CollectionScreen(viewModel: widget.viewModel, embedded: true),
          HelpersScreen(viewModel: widget.viewModel, embedded: true),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Show the tap bar only on the game tab.
          if (_tabIndex == 0) TapBar(viewModel: widget.viewModel),
          NavigationBar(
            selectedIndex: _tabIndex,
            onDestinationSelected: (i) => setState(() => _tabIndex = i),
            backgroundColor: RareRollColors.panel,
            indicatorColor: RareRollColors.mint.withValues(alpha: .15),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.style_outlined),
                selectedIcon: Icon(Icons.style),
                label: 'Packs',
              ),
              NavigationDestination(
                icon: Icon(Icons.storefront_outlined),
                selectedIcon: Icon(Icons.storefront),
                label: 'Shop',
              ),
              NavigationDestination(
                icon: Icon(Icons.bolt_outlined),
                selectedIcon: Icon(Icons.bolt),
                label: 'Upgrades',
              ),
              NavigationDestination(
                icon: Icon(Icons.collections_bookmark_outlined),
                selectedIcon: Icon(Icons.collections_bookmark),
                label: 'Collection',
              ),
              NavigationDestination(
                icon: Icon(Icons.auto_awesome_outlined),
                selectedIcon: Icon(Icons.auto_awesome),
                label: 'Helpers',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The main game view – previously the entire GameScreen body.
class _GameTab extends StatelessWidget {
  const _GameTab({required this.viewModel});
  final PackViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListenableBuilder(
                listenable: viewModel,
                builder: (context, _) {
                  final active = viewModel.activePack;
                  final previous = viewModel.repeatPack;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: const BoxDecoration(
                          color: RareRollColors.panel,
                          border: Border(
                            left: BorderSide(
                              color: RareRollColors.gold,
                              width: 3,
                            ),
                          ),
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 16,
                          runSpacing: 8,
                          children: [
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                '${viewModel.coins} coins',
                                key: const ValueKey('coin-balance'),
                                style: RareRollTheme.heading.copyWith(
                                  color: RareRollColors.gold,
                                ),
                              ),
                            ),
                            Text(
                              'Opened: ${viewModel.packsOpened}',
                              key: const ValueKey('packs-opened'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (active != null) ...[
                        Text(
                          '${viewModel.packTotal} ${viewModel.packTotal == 1 ? 'pack' : 'packs'} in stack',
                          key: const ValueKey('pack-stack-count'),
                          textAlign: TextAlign.center,
                          style: RareRollTheme.heading.copyWith(
                            color: RareRollColors.mint,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          active.name,
                          textAlign: TextAlign.center,
                          style:
                              RareRollTheme.heading.copyWith(fontSize: 18),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Paid ${active.price} coins • ${active.cardCountLabel} • ${viewModel.tapsRequired} progress',
                          textAlign: TextAlign.center,
                          style:
                              const TextStyle(color: RareRollColors.muted),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: PackButton(
                            onTap: viewModel.tapPack,
                            stackCount: viewModel.packTotal,
                            width: (constraints.maxHeight * 0.28)
                                .clamp(120.0, 192.0)
                                .clamp(
                                  0.0,
                                  (constraints.maxWidth - 88)
                                      .clamp(0.0, 192.0),
                                ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          viewModel.nextPack == null
                              ? 'Last pack in your stack'
                              : 'Next: ${viewModel.nextPack!.name}',
                          textAlign: TextAlign.center,
                          style:
                              const TextStyle(color: RareRollColors.muted),
                        ),
                      ] else ...[
                        const Icon(
                          Icons.style_outlined,
                          size: 48,
                          color: RareRollColors.slate,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          viewModel.lastCard == null
                              ? 'Your next discovery starts here.'
                              : 'Stack complete.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Buy packs in the shop to fill your stack.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: RareRollColors.muted),
                        ),
                      ],
                      const SizedBox(height: 20),
                      if (active == null && previous != null) ...[
                        FilledButton(
                          key: const ValueKey('buy-same'),
                          onPressed: viewModel.canBuy(previous.id)
                              ? viewModel.buySamePack
                              : null,
                          child: Text(
                            'Buy Same Pack • ${previous.price} coins',
                            textAlign: TextAlign.center,
                          ),
                        ),
                        if (viewModel.coins < previous.price)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Need ${previous.price - viewModel.coins} more coins. Sell a card below.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        const SizedBox(height: 8),
                      ],
                      // ── Helper drop notification ──
                      if (viewModel.lastHelper != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: RareRollColors.panel,
                            border: Border.all(
                              color: RareRollColors.gold,
                              width: 2,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.auto_awesome,
                                color: RareRollColors.gold,
                                size: 28,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'HELPER FOUND!',
                                      style: RareRollTheme.heading.copyWith(
                                        color: RareRollColors.gold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      '${viewModel.lastHelper!.name} — ${viewModel.lastHelper!.description}',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 24),
                      CardReveal(
                        card: viewModel.lastCard,
                        rewards: viewModel.lastRewards,
                        packNumber: viewModel.packsOpened,
                      ),
                      if (viewModel.lastCard != null) ...[
                        const SizedBox(height: 16),
                        CardSales(viewModel: viewModel),
                      ],
                      const SizedBox(height: 16),
                      const Text(
                        'Progress saved automatically',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: RareRollColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
