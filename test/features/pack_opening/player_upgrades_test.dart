import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';

import 'test_catalog.dart';

void main() {
  test('tap upgrade spends exactly once and applies to partial progress immediately', () {
    final game = PackGame(catalog: testCatalog(100));
    game.tap();
    game.tap();
    expect(game.buyTapUpgrade(), true);
    expect(game.coins, 70);
    expect(game.progress, 2);
    expect(game.effectiveTapPower, 2);
    expect(game.tapsRemaining, 4);
    completeModel(game);
    expect(game.packsOpened, 1);
    game.finishOpening();
    expect(game.progress, 0);
  });
  test('spending final coins on a tap upgrade leaves a playable free pack', () {
    final game = PackGame(catalog: testCatalog(30));
    expect(game.upgradeWouldStrandPlayer, false);
    expect(game.buyTapUpgrade(), true);
    expect(game.coins, 0);
    expect(game.canTap, true);
    expect(game.buyTapUpgrade(), false);
  });
  test('upgrades preserve caps and configured doubling costs', () {
    final game = PackGame(catalog: testCatalog(1000000));
    for (var i = 0; i < 10; i++) {
      expect(game.tapUpgradeCost, 30 * (1 << i));
      expect(game.autoTapperCost, 200 * (1 << i));
      expect(game.buyTapUpgrade(), true);
      expect(game.buyAutoTapper(), true);
    }
    expect(game.buyTapUpgrade(), false);
    expect(game.buyAutoTapper(), false);
  });
  test('high tap strength discards overflow at the opening boundary', () {
    final game = PackGame(catalog: testCatalog(1000000));
    for (var i = 0; i < 10; i++) {
      game.buyTapUpgrade();
    }
    game.tap();
    expect(game.packsOpened, 1);
    expect(game.tap(), false);
    game.finishOpening();
    expect(game.progress, 0);
    expect(game.packsOpened, 1);
  });
}
