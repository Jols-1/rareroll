import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/core/theme/rare_roll_theme.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';
import 'package:rareroll/features/pack_opening/views/game_screen.dart';
import 'package:rareroll/features/pack_opening/views/settings_screen.dart';
import 'package:rareroll/features/pack_opening/views/widgets/pack_button.dart';
import 'package:rareroll/features/pack_opening/views/widgets/pixel_art.dart';

void main() {
  void compact(WidgetTester tester, double scale) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  testWidgets(
    'compact enlarged reset actions remain readable and cancel safely',
    (tester) async {
      compact(tester, 2);
      final game = PackGame()..buyPack('beginner');
      final vm = PackViewModel(game: game);
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: RareRollTheme.dark,
          home: SettingsScreen(viewModel: vm),
        ),
      );
      final trigger = find.byKey(const ValueKey('clear-save'));
      await tester.ensureVisible(trigger);
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Cancel'));
      await tester.pumpAndSettle();
      final label = tester.widget<Text>(find.text('Cancel'));
      final element = tester.element(find.text('Cancel'));
      final size = tester.getSize(find.text('Cancel'));
      final painter = TextPainter(
        text: TextSpan(
          text: 'Cancel',
          style: DefaultTextStyle.of(element).style.merge(label.style),
        ),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(element),
      )..layout(maxWidth: size.width);
      expect(
        painter.height,
        lessThanOrEqualTo(size.height + .1),
        reason: 'The action label must not be clipped by a fixed-height button',
      );
      painter.dispose();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(vm.coins, 30);
      expect(vm.packTotal, 1);
      expect(tester.takeException(), isNull);
    },
  );

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'desk header clears the pack at ${scale}x text without moving its anchor',
      (tester) async {
        compact(tester, scale);
        final game = PackGame()
          ..buyPack('beginner')
          ..buyPack('beginner');
        final vm = PackViewModel(game: game);
        addTearDown(vm.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: RareRollTheme.dark,
            home: GameScreen(viewModel: vm),
          ),
        );
        await tester.pumpAndSettle();
        final stack = tester.getRect(
          find.byKey(const ValueKey('pack-stack-count')),
        );
        final art = find
            .descendant(
              of: find.byType(PackButton),
              matching: find.byType(PixelArt),
            )
            .last;
        final artRect = tester.getRect(art);
        // The visible foil starts two pixels below the sprite's 96px bounds.
        expect(
          stack.bottom + 2,
          lessThanOrEqualTo(artRect.top + artRect.height * 2 / 96),
          reason: 'Header must clear the top pack artwork',
        );
        final anchor = tester.getCenter(
          find.byKey(const ValueKey('pack-anchor')),
        );
        vm.tapPack();
        await tester.pumpAndSettle();
        expect(
          tester.getCenter(find.byKey(const ValueKey('pack-anchor'))),
          anchor,
        );
        expect(
          find.byKey(const ValueKey('tap-bar')).hitTestable(),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
