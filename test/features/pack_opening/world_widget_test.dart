import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/core/theme/rare_roll_theme.dart';
import 'package:rareroll/features/pack_opening/models/game_catalog.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';
import 'package:rareroll/features/pack_opening/views/game_screen.dart';

void main() {
  for (final scenario in [(320.0, true), (390.0, true), (390.0, false)]) {
    final (width, reduced) = scenario;
    testWidgets(
      'world announcement follows opening and preserves pack anchor at $width reduced=$reduced',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 844);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final worlds = jsonDecode(
          File('test/features/pack_opening/world_contract_fixture.json')
              .readAsStringSync(),
        ) as Map<String, dynamic>;
        worlds['worlds'][1]['background'] = '/assets/grove.svg';
        final catalog = GameCatalog.fromJson({
          'version': 1,
          'catalog': {...GameCatalog.starter().toJson(), 'worlds': worlds},
        }, Uri.parse('https://fixture.test/catalog.php'));
        final game = PackGame(catalog: catalog);
        final state = game.toJson();
        state.addAll({
          'stage': 24,
          'stageProgress': 0,
          'rewardedThroughStage': 23,
        });
        state['stageContract'] = {
          ...catalog.stages.at(24).toJson(),
          'required': 1,
        };
        (state['activePack'] as Map)['progress'] = 9;
        game.loadFromJson(state);
        final vm = PackViewModel(game: game)..setReducedMotion(reduced);
        addTearDown(vm.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: RareRollTheme.dark,
            home: GameScreen(viewModel: vm),
          ),
        );
        final anchor = tester.getCenter(
          find.byKey(const ValueKey('pack-anchor')),
        );
        expect(find.textContaining('Workshop / Next Stage 25'), findsOneWidget);
        vm.tapPack();
        expect(vm.currentWorld.id, 'workshop');
        expect(find.text('Entered Enchanted Forest'), findsNothing);
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        expect(vm.currentWorld.id, 'enchanted_forest');
        expect(find.text('Entered Enchanted Forest'), findsOneWidget);
        expect(
          tester.getCenter(find.byKey(const ValueKey('pack-anchor'))),
          anchor,
        );
        for (var frame = 0; frame < 40; frame++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.text('Entered Enchanted Forest'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
