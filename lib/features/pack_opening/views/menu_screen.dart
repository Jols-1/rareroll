import 'package:flutter/material.dart';

import '../../../core/theme/rare_roll_theme.dart';
import '../view_models/pack_view_model.dart';
import 'game_screen.dart';
import 'widgets/pixel_art.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key, required this.viewModel});
  final PackViewModel viewModel;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: viewModel, builder: (context, _) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'ONE MORE PACK.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: RareRollColors.mint,
                    letterSpacing: 4,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 12),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'RAREROLL',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 5,
                      color: RareRollColors.cream,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                const Center(child: SizedBox(width: 144, child: PixelArt())),
                const SizedBox(height: 32),
                const Text(
                  'Five packs. A collection to discover.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Buy a pack. Find a card. Sell and repeat.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: RareRollColors.muted),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: viewModel.isLoading ? null : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => GameScreen(viewModel: viewModel),
                    ),
                  ),
                  child: const Text('PLAY'),
                ),
                const SizedBox(height: 12),
                if (viewModel.saveStatus != null)
                  Text(viewModel.saveStatus!, textAlign: TextAlign.center, style: const TextStyle(color: RareRollColors.muted, fontSize: 12)),
                TextButton(
                  onPressed: viewModel.isLoading ? null : () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Clear save?'),
                        content: const Text('This will reset all progress: coins, cards, upgrades, and helpers.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Clear')),
                        ],
                      ),
                    );
                    if (confirmed == true) viewModel.clearSave();
                  },
                  child: const Text('Clear save data'),
                ),
                const SizedBox(height: 24),
                Text(viewModel.isLoading ? 'Loading local catalog...' : viewModel.catalogStatus, textAlign: TextAlign.center),
                if (viewModel.catalogError != null) Text(viewModel.catalogError!, textAlign: TextAlign.center),
                if (viewModel.canReloadCatalog) TextButton(onPressed: viewModel.loadCatalog, child: const Text('Reload catalog')),
                if (viewModel.sessionStarted) const Text('Catalog updates apply next launch.', textAlign: TextAlign.center),
                const Text(
                  'FULL CATALOG • 03',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: RareRollColors.muted,
                    fontSize: 11,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  ));
}
