import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/core/theme/rare_roll_theme.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';
import 'package:rareroll/features/pack_opening/views/upgrades_screen.dart';

Future<PackViewModel> showShop(
  WidgetTester tester,
  Size size, {
  double scale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final game = PackGame();
  game.loadFromJson({...game.toJson(), 'coins': 1000000});
  final vm = PackViewModel(game: game)..setReducedMotion(true);
  addTearDown(vm.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: RareRollTheme.dark,
      home: MediaQuery(
        data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
        child: Scaffold(body: UpgradesScreen(viewModel: vm, embedded: true)),
      ),
    ),
  );
  return vm;
}

void main() {
  testWidgets(
    'bulk shop purchases unlock next shop and previous effects stay active',
    (tester) async {
      final vm = await showShop(tester, const Size(390, 844));
      await tester.tap(find.byKey(const ValueKey('bulk-100')));
      await tester.pump();
      for (final key in [
        'buy-tap-upgrade',
        'buy-auto-tapper',
        'buy-workshop_tap_percent',
        'buy-workshop_critical_chance',
        'buy-workshop_critical_bonus',
      ]) {
        final button = find.byKey(ValueKey(key));
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
      }
      expect(vm.upgradeShops.length, 2);
      expect(vm.tapStrengthLevel, 10);
      expect(vm.autoTapperLevel, 10);
      final second = find.widgetWithText(ChoiceChip, 'The foundry');
      await tester.ensureVisible(second);
      await tester.tap(second);
      await tester.pumpAndSettle();
      expect(find.text('Forged grip'), findsOneWidget);
      expect(vm.autoProgressPerSecond, 5);
      final first = find.widgetWithText(ChoiceChip, 'The workshop');
      await tester.ensureVisible(first);
      await tester.tap(first);
      await tester.pumpAndSettle();
      expect(find.text('Tap Strength'), findsOneWidget);
      expect(vm.upgradeLevel('legacy_tap'), 10);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'displayed quote is honored across bulk-mode changes and duplicate callbacks',
    (tester) async {
      final vm = await showShop(tester, const Size(390, 844));
      final button = find.byKey(const ValueKey('buy-tap-upgrade'));
      await tester.ensureVisible(button);
      final buy = tester.widget<FilledButton>(button).onPressed!;
      await tester.ensureVisible(find.byKey(const ValueKey('bulk-10')));
      await tester.tap(
        find.byKey(const ValueKey('bulk-10')),
      ); // No rebuild before invoking the captured quote.
      buy();
      buy();
      await tester.pumpAndSettle();
      expect(vm.tapStrengthLevel, 1);
      expect(vm.coins, 999970);
      expect(
        tester
            .widget<ChoiceChip>(find.byKey(const ValueKey('bulk-10')))
            .selected,
        true,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('shop remains readable at narrow portrait and enlarged text', (
    tester,
  ) async {
    await showShop(tester, const Size(320, 568), scale: 2);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final button = find.byKey(const ValueKey('buy-tap-upgrade'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
  });
}
