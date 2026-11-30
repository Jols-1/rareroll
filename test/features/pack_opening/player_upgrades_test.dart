import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/features/pack_opening/models/game_catalog.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';
import 'package:rareroll/features/pack_opening/views/game_screen.dart';

PackGame fundedGame(int coins) {
  final stock = GameCatalog.starter();
  return PackGame(
    catalog: GameCatalog(
      version: 0,
      startingCoins: coins,
      rarities: stock.rarities,
      packs: stock.packs,
      cards: stock.cards,
    ),
  );
}

void main() {
  test('upgrade rejection preserves coins and protects starting economy', () {
    final game = PackGame();
    expect(game.buyTapUpgrade(), isFalse);
    expect(game.coins, 30);
    expect(game.tapStrengthLevel, 0);
    game.buyPack('beginner');
    expect(game.buyTapUpgrade(), isFalse);
    expect(game.coins, 20);
  });

  test('upgrades charge escalating prices and stop at the cap', () {
    final game = fundedGame(100000);
    var spent = 0;
    for (var level = 0; level < 10; level++) {
      final cost = 30 * (1 << level);
      expect(game.tapUpgradeCost, cost);
      expect(game.buyTapUpgrade(), isTrue);
      spent += cost;
      expect(game.coins, 100000 - spent);
      expect(game.tapStrength, level + 2);
    }
    expect(game.buyTapUpgrade(), isFalse);
    expect(game.coins, 100000 - spent);
  });

  test('partial progress survives upgrade; overshoot awards exactly once', () {
    final game = fundedGame(100);
    game.buyPack('beginner');
    game.tap();
    expect(game.buyTapUpgrade(), isTrue);
    expect(game.coins, 60);
    expect(game.progress, 1);
    expect(game.tapsRemaining, 5);
    for (var i = 0; i < 4; i++) {
      game.tap();
    }
    expect(game.progress, 9);
    expect(game.tapsRemaining, 1);
    game.tap();
    expect(game.packsOpened, 1);
    expect(game.lastRewards.length, 1);
    expect(game.activePack, isNull);
    expect(game.progress, 0);
    expect(game.tap(), isFalse);
    game.buyPack('beginner');
    expect(game.tapsRemaining, 5);
    expect(game.progress, 0);
  });

  test(
    'an upgraded completion discards overflow before the next queued pack',
    () {
      final game = fundedGame(100);
      game.buyPack('beginner');
      game.buyPack('beginner');
      game.tap();
      game.buyTapUpgrade();
      for (var i = 0; i < 5; i++) {
        game.tap();
      }
      expect(game.packsOpened, 1);
      expect(game.packTotal, 1);
      expect(game.activePack!.id, 'beginner');
      expect(game.progress, 0);
      expect(game.coins, 50);
      game.tap();
      expect(game.progress, 2);
      expect(game.packsOpened, 1);
    },
  );

  test(
    'stored packs, active packs and owned cards provide a recovery path',
    () {
      final game = fundedGame(40);
      game.buyPack('beginner');
      expect(game.canUpgradeTap, isTrue);
      expect(game.canUpgradeTap, isTrue);
      for (var i = 0; i < 10; i++) {
        game.tap();
      }
      expect(game.canUpgradeTap, isTrue);
      expect(game.buyTapUpgrade(), isTrue);
      expect(game.coins, 0);
      game.sellAll();
      expect(game.canBuy('beginner'), isTrue);
    },
  );

  for (final width in [320.0, 1440.0]) {
    testWidgets('upgrade navigation and tapping at width $width', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 900);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final vm = PackViewModel(game: fundedGame(40));
      addTearDown(vm.dispose);
      vm.buyPack('beginner');
      vm.tapPack();
      await tester.pumpWidget(
        MaterialApp(
          home: GameScreen(viewModel: vm),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
        ),
      );
      final upgrades = find.byKey(const ValueKey('upgrades'));
      await tester.ensureVisible(upgrades);
      await tester.tap(upgrades);
      await tester.pumpAndSettle();
      final buy = find.byKey(const ValueKey('buy-tap-upgrade'));
      await tester.ensureVisible(buy);
      await tester.tap(buy);
      await tester.pumpAndSettle();
      expect(find.text('Level 1 / 10'), findsOneWidget);
      expect(find.text('0 coins'), findsOneWidget);
      expect(tester.widget<FilledButton>(buy).onPressed, isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(vm.progress, 1);
      final pack = find.byKey(const ValueKey('pack-button'));
      await tester.ensureVisible(pack);
      await tester.tap(pack);
      await tester.pumpAndSettle();
      expect(vm.progress, 3);
      expect(find.text('4 taps to open'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
