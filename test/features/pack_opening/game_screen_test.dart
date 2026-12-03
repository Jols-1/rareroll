import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/core/theme/rare_roll_theme.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';
import 'package:rareroll/features/pack_opening/views/game_screen.dart';

import 'test_catalog.dart';

void main() {
  testWidgets(
    'navigation and Settings preserve partial automatic-pack progress',
    (tester) async {
      final vm = PackViewModel(game: PackGame(catalog: testCatalog(1000)));
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: RareRollTheme.dark,
          home: GameScreen(viewModel: vm),
        ),
      );
      vm.tapPack();
      vm.tapPack();
      for (final label in [
        'Upgrades',
        'Collection',
        'Special Cards',
        'Packs',
      ]) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(vm.progress, 2);
        expect(vm.coins, 1000);
      }
      expect(find.text('Shop'), findsNothing);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(vm.progress, 2);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(vm.progress, 2);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'rapid input during reveal cannot consume a second pack; finds remain saleable',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final vm = PackViewModel(game: PackGame(catalog: testCatalog()));
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: RareRollTheme.dark,
          home: GameScreen(viewModel: vm),
        ),
      );
      await tester.pumpAndSettle();
      final anchor = tester.getRect(find.byKey(const ValueKey('pack-anchor')));
      for (var i = 0; i < 100; i++) {
        vm.tapPack();
      }
      await tester.pump();
      expect(vm.packsOpened, 1);
      expect(vm.canTap, false);
      expect(vm.coins, 30);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(vm.canTap, true);
      expect(vm.ownedCardTotal, 1);
      expect(tester.getRect(find.byKey(const ValueKey('pack-anchor'))), anchor);
      await tester.tap(find.byKey(const ValueKey('reveal-stack')));
      await tester.pumpAndSettle();
      expect(find.text('YOUR FINDS'), findsOneWidget);
      vm.sellAll();
      await tester.pumpAndSettle();
      expect(vm.ownedCardTotal, 0);
      expect(vm.discoveredCount, 1);
      expect(vm.coins, greaterThan(30));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'reduced motion and navigation away cannot strand the opening interval',
    (tester) async {
      final game = PackGame(catalog: testCatalog())..setReducedMotion(true);
      final vm = PackViewModel(game: game);
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: RareRollTheme.dark,
          home: GameScreen(viewModel: vm),
        ),
      );
      for (var i = 0; i < 10; i++) {
        vm.tapPack();
      }
      await tester.tap(find.text('Collection'));
      await tester.pumpAndSettle();
      expect(vm.canTap, true);
      expect(vm.packsOpened, 1);
      expect(vm.ownedCardTotal, 1);
      await tester.tap(find.text('Packs'));
      await tester.pumpAndSettle();
      expect(vm.progress, 0);
      expect(vm.packsOpened, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
