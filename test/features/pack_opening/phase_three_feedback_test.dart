import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';

import 'test_catalog.dart';

void main() {
  testWidgets(
    'feedback describes taps, committed opening, sale and upgrade deltas',
    (tester) async {
      final vm = PackViewModel(game: PackGame(catalog: testCatalog(1000)));
      addTearDown(vm.dispose);
      expect(vm.buyPack('missing'), false);
      expect(vm.feedback, isNull);
      vm.tapPack();
      expect(vm.feedback!.kind, GameFeedbackKind.manual);
      expect(vm.feedback!.progress, 1);
      expect(vm.feedback!.coinDelta, 0);
      for (var i = 1; i < 10; i++) {
        vm.tapPack();
      }
      expect(vm.feedback!.completed, true);
      expect(vm.feedback!.discoveries, 1);
      expect(vm.feedback!.packTierId, 'beginner');
      final serial = vm.feedback!.serial;
      vm.tapPack();
      expect(vm.feedback!.serial, serial);
      final total = vm.saleTotal;
      vm.sellAll();
      expect(vm.feedback!.earnings, total);
      expect(vm.feedback!.coinDelta, total);
      await tester.pump(const Duration(seconds: 2));
      vm.buyTapUpgrade();
      expect(vm.feedback!.coinDelta, -30);
      expect(vm.feedback!.upgrade, true);
    },
  );
  testWidgets(
    'automatic receipts report all earnings with no hidden pack charge',
    (tester) async {
      final game = PackGame(catalog: testCatalog(1000))
        ..unlockAutoSell()
        ..setAutoSellEnabled(true)
        ..buyAutoTapper();
      final vm = PackViewModel(game: game);
      addTearDown(vm.dispose);
      final before = vm.coins;
      for (var i = 0; i < 20; i++) {
        vm.advanceAutomation(1);
      }
      expect(vm.packsOpened, 1);
      expect(vm.feedback!.kind, GameFeedbackKind.automatic);
      expect(vm.feedback!.earnings, greaterThan(0));
      expect(vm.coins, before + vm.feedback!.earnings);
      await tester.pump(const Duration(seconds: 2));
      expect(vm.canTap, true);
    },
  );
}
