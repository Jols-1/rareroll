import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/core/theme/rare_roll_theme.dart';
import 'package:rareroll/features/pack_opening/models/card_definition.dart';
import 'package:rareroll/features/pack_opening/models/pack_definition.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/services/card_generator.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';
import 'package:rareroll/features/pack_opening/views/game_screen.dart';

import 'test_catalog.dart';

// Injected transaction results only: production pools/probabilities are untouched.
class ScriptedCards extends CardGenerator {
  ScriptedCards(this.sequence, {this.count = 1});
  final List<CardDefinition> sequence;
  final int count;
  int cursor = 0;
  @override
  int cardCount(PackDefinition pack) => count;
  @override
  CardDefinition draw([
    PackDefinition pack = PackCatalog.beginner,
    List<CardDefinition> pool = CardGenerator.cards,
  ]) => sequence[cursor++ % sequence.length];
}

void main() {
  for (final rarity in ['common', 'uncommon', 'rare', 'epic', 'legendary']) {
    test(
      '$rarity discoveries survive sale and cold restore between free openings',
      () {
        final card = CardGenerator.cards.firstWhere(
          (c) => c.rarity.id == rarity,
        );
        final game = PackGame(
          catalog: testCatalog(1000),
          generator: ScriptedCards([card]),
        );
        completeModel(game);
        expect(game.lastFirstDiscoveries, [true]);
        game.sellAll();
        game.finishOpening();
        completeModel(game);
        expect(game.lastFirstDiscoveries, [false]);
        game.sellAll();
        final restored = PackGame(catalog: testCatalog())
          ..loadFromJson(game.toJson());
        expect(restored.isDiscovered(card.id), true);
        expect(restored.ownedCardTotal, 0);
        expect(restored.packsOpened, 2);
      },
    );
  }
  test('only first repeated copy in a multi-card opening is a discovery', () {
    final card = CardGenerator.cards.first;
    final game = PackGame(
      catalog: testCatalog(),
      generator: ScriptedCards([card], count: 5),
    );
    completeModel(game);
    expect(game.lastFirstDiscoveries, [true, false, false, false, false]);
    expect(game.ownedCardTotal, 5);
    game.finishOpening();
    expect(game.canTap, true);
  });
  for (final rarity in ['epic', 'legendary']) {
    testWidgets(
      '$rarity reveal completes before the next pack and leaves no pending ticker',
      (tester) async {
        final card = CardGenerator.cards.firstWhere(
          (c) => c.rarity.id == rarity,
        );
        final vm = PackViewModel(
          game: PackGame(
            catalog: testCatalog(),
            generator: ScriptedCards([card]),
          ),
        );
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
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(vm.canTap, false);
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(vm.canTap, true);
        expect(vm.ownedCardTotal, 1);
        expect(find.byKey(const ValueKey('reveal-stack')), findsOneWidget);
        expect(tester.binding.transientCallbackCount, 0);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
