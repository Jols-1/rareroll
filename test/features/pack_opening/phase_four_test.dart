import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/core/theme/game_tokens.dart';
import 'package:rareroll/core/theme/rare_roll_theme.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';
import 'package:rareroll/features/pack_opening/views/upgrades_screen.dart';

import 'test_catalog.dart';

void main() {
  test('next benefits equal real purchases at every helper level and cap', () {
    for (var helper = 0; helper <= 5; helper++) {
      final game = PackGame(catalog: testCatalog(1000000));
      game.helpers.loadFrom({'swift_hand': helper, 'clockwork_owl': helper});
      for (var level = 0; level < 10; level++) {
        final tap = game.nextEffectiveTapPower;
        final auto = game.nextAutoProgressPerSecond;
        expect(game.buyTapUpgrade(), isTrue);
        expect(game.buyAutoTapper(), isTrue);
        expect(game.effectiveTapPower, tap);
        expect(game.autoProgressPerSecond, auto);
      }
      expect(game.nextEffectiveTapPower, game.effectiveTapPower);
      expect(game.nextAutoProgressPerSecond, game.autoProgressPerSecond);
      expect(game.buyTapUpgrade(), isFalse);
      expect(game.buyAutoTapper(), isFalse);
    }
    expect(GameNumbers.progressRate(1.125), '1.125');
    expect(GameNumbers.progressRate(0.625), '0.625');
    expect(GameNumbers.progressRate(10), '10');
    expect(GameNumbers.progressRate(0), '0');
  });

  for (final size in [
    const Size(360, 800),
    const Size(390, 844),
    const Size(412, 915),
  ]) {
    testWidgets(
      'upgrades retain scroll and geometry while benefits update at $size',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final game = PackGame(catalog: testCatalog(10000));
        game.helpers.loadFrom({'swift_hand': 1, 'clockwork_owl': 1});
        final vm = PackViewModel(game: game);
        addTearDown(vm.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: RareRollTheme.dark,
            home: Scaffold(body: UpgradesScreen(viewModel: vm, embedded: true)),
          ),
        );
        final scrollable = find.byType(Scrollable).first;
        await tester.drag(scrollable, const Offset(0, -70));
        await tester.pumpAndSettle();
        final scroll = tester.state<ScrollableState>(scrollable).position;
        final offset = scroll.pixels;
        final row = find.byKey(const ValueKey('upgrade-row-buy-tap-upgrade'));
        final before = tester.getRect(row);
        for (var i = 0; i < 3; i++) {
          final expected = vm.nextTapStrength;
          await tester.tap(find.byKey(const ValueKey('buy-tap-upgrade')));
          await tester.pumpAndSettle();
          expect(vm.tapStrength, expected);
          expect(tester.getRect(row), before);
          expect(scroll.pixels, offset);
        }
        expect(vm.tapStrengthLevel, 3);
        expect(vm.coins, 9790);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
