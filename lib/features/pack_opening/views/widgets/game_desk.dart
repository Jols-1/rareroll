import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/game_tokens.dart';
import '../../view_models/pack_view_model.dart';
import 'card_reveal.dart';
import 'card_sales.dart';
import 'game_panel.dart';
import 'game_modal.dart';
import 'game_surface.dart';
import 'pack_button.dart';
import 'pixel_art.dart';
import 'table_card_reveal.dart';
import 'tap_bar.dart';
import 'progress_meter.dart';
import 'game_feedback.dart';
import 'visible_game_builder.dart';

/// Fixed table coordinates are independent of rewards, queue length and sales.
class GameDesk extends StatefulWidget {
  const GameDesk({super.key, required this.viewModel});
  final PackViewModel viewModel;
  @override
  State<GameDesk> createState() => _GameDeskState();
}

class _GameDeskState extends State<GameDesk> {
  final _sceneKey = GlobalKey();
  PackViewModel get viewModel => widget.viewModel;
  void _tapAt(Offset globalPosition) {
    final box = _sceneKey.currentContext!.findRenderObject()! as RenderBox;
    final local = box.globalToLocal(globalPosition);
    viewModel.tapPack(position: (x: local.dx, y: local.dy));
  }

  @override
  Widget build(BuildContext context) => VisibleGameBuilder(
    listenable: viewModel,
    builder: (context) => LayoutBuilder(
      builder: (context, bounds) {
        final vm = viewModel;
        final scaler = MediaQuery.textScalerOf(context);
        final largeText = scaler.scale(12) > 16;
        final center = Offset(
          bounds.maxWidth * .5,
          bounds.maxHeight * GameTokens.packCenterY,
        );
        // Give enlarged labels real room above the fixed gameplay anchor.
        // The decorative eyebrow yields first; only compact packs shrink.
        final headerBottom =
            13 + scaler.scale(23) * 1.05 + 6 + scaler.scale(12) * 1.45;
        final packWidth = math.min(
          largeText
              ? ((center.dy - headerBottom - 12) / .75).clamp(48.0, 176.0)
              : 176.0,
          math.min(
            bounds.maxWidth * .43,
            ((bounds.maxHeight * .595 - 154) / .8).clamp(76.0, 176.0),
          ),
        );
        final corner = Offset(bounds.maxWidth - 59, bounds.maxHeight - 247);
        final active = vm.activePack;
        return Stack(
          key: _sceneKey,
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: center.dx - (packWidth + 110) / 2,
              top: center.dy - (packWidth * 1.7 + 110) / 2 + 20,
              width: packWidth + 110,
              height: packWidth * 1.7 + 110,
              child: const GameOpeningMat(),
            ),
            Positioned(
              top: 13,
              left: 20,
              right: 20,
              child: Column(
                children: [
                  if (!largeText) ...[
                    const Text('THE OPENING TABLE', style: GameTokens.eyebrow),
                    const SizedBox(height: 5),
                  ],
                  Text(
                    active?.name ?? 'Your next discovery',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GameTokens.title.copyWith(fontSize: 23),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    vm.storedPackTotal > 0
                        ? '${vm.storedPackTotal} previously purchased packs remaining'
                        : 'Free packs spawn automatically',
                    key: const ValueKey('pack-stack-count'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: GameTokens.paper,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: center.dx - (packWidth + 40) / 2,
              top: center.dy - (packWidth * 1.5 + 40) / 2,
              width: packWidth + 40,
              height: packWidth * 1.5 + 40,
              child: Center(
                key: const ValueKey('pack-anchor'),
                child: active == null
                    ? Opacity(
                        opacity: .25,
                        child: SizedBox(
                          width: packWidth,
                          child: const PixelArt(),
                        ),
                      )
                    : PackButton(
                        width: packWidth,
                        onTap: () {
                          if (vm.canTap) vm.tapPack();
                        },
                        onTapAt: (position) {
                          if (vm.canTap) _tapAt(position);
                        },
                        stackCount: vm.packTotal,
                        tierId: active.id,
                        progress: vm.progressFraction,
                        reducedMotion: vm.reducedMotion,
                        feedback: vm.feedback,
                      ),
              ),
            ),
            Positioned(
              top: center.dy + packWidth * .80 + 18,
              left: center.dx - (packWidth + 20) / 2,
              width: packWidth + 20,
              child: active != null
                  ? ProgressMeter(
                      progress: vm.progress,
                      requiredTaps: vm.tapsRequired,
                      fraction: vm.progressFraction,
                      remaining: vm.tapsRemaining,
                      completion: vm.packsOpened,
                    )
                  : Text(
                      vm.lastCard == null
                          ? 'Preparing your next pack...'
                          : 'Opening... Next pack arrives automatically.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: GameTokens.paper,
                        fontSize: 12,
                      ),
                    ),
            ),
            Positioned.fill(
              child: PackTapFeedback(feedback: vm.feedback, center: center),
            ),
            Positioned.fill(
              child: TableCardReveal(
                cards: vm.lastRewards,
                stackCards: vm.tableStackCards,
                unsoldCardCount: vm.ownedCardTotal,
                packTierId:
                    vm.feedback?.packTierId ?? vm.repeatPack?.id ?? 'beginner',
                event: vm.packsOpened,
                openingEvents: vm.openingEvents,
                center: center,
                corner: corner,
                cardWidth: packWidth * .95,
                onInspect: () => _showFinds(context),
              ),
            ),
            if (active != null)
              Positioned(
                top: largeText ? math.max(83, headerBottom + 6) : 83,
                right: 14,
                width: 48,
                height: 48,
                child: IconButton(
                  tooltip: 'Pack info',
                  style: IconButton.styleFrom(
                    backgroundColor: GameTokens.outline.withValues(alpha: .8),
                    foregroundColor: GameTokens.paper,
                  ),
                  icon: const Icon(Icons.info_outline_rounded),
                  onPressed: () => showGameSheet<void>(
                    context: context,
                    builder: (context) => SafeArea(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(active.name, style: GameTokens.title),
                            const SizedBox(height: 16),
                            Text(
                              '${active.cardCountLabel} / ${active.tapsRequired} durability',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              vm.nextPack == null
                                  ? 'Next pack spawns automatically'
                                  : 'Next: ${vm.nextPack!.name}',
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Auto-Sell: ${vm.autoSellEnabled ? 'on' : 'off'}',
                            ),

                            const SizedBox(height: 16),
                            SizedBox(
                              height: 52,
                              child: GameButton(
                                color: GameTokens.information,
                                onPressed: () => dismissGameModal(context),
                                child: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('Back to table'),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (vm.lastHelper != null)
              Positioned(
                top: 86,
                left: 20,
                right: 20,
                child: Text(
                  'Special Card found: ${vm.lastHelper!.name}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: GameTokens.gold,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 4,
              height: 94,
              child: TapBar(viewModel: vm),
            ),
            if (vm.saveBlocked ||
                vm.saveStatus?.startsWith('Save failed') == true)
              Positioned(
                top: 82,
                left: 20,
                right: 20,
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    vm.saveStatus!,
                    style: const TextStyle(
                      color: GameTokens.paper,
                      backgroundColor: GameTokens.outline,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );

  void _showFinds(BuildContext context) => showGameSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .72,
      minChildSize: .35,
      maxChildSize: .94,
      builder: (context, scroll) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Expanded(
                  child: Text('YOUR FINDS', style: GameTokens.title),
                ),
                IconButton(
                  tooltip: 'Close finds',
                  onPressed: () => dismissGameModal(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: viewModel,
              builder: (context, _) => ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  CardReveal(
                    card: viewModel.lastCard,
                    rewards: viewModel.lastRewards,
                    packNumber: viewModel.packsOpened,
                    autoSaleCoins: viewModel.lastAutoSale,
                    reducedMotion: viewModel.reducedMotion,
                  ),
                  const SizedBox(height: 20),
                  CardSales(viewModel: viewModel),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
