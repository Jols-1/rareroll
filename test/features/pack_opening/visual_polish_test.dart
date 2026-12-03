import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/app.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/services/save_repository.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';
import 'package:rareroll/features/pack_opening/views/loading_screen.dart';
import 'package:rareroll/features/pack_opening/views/widgets/game_motion_widgets.dart';

class DeferredSave implements SaveRepository {
  final pending = Completer<Map<String, dynamic>?>();
  int writes = 0;
  @override
  Future<Map<String, dynamic>?> load() => pending.future;
  @override
  Future<void> save(Map<String, dynamic> state) async {
    writes++;
  }

  @override
  Future<void> clear() async {}
}

void main() {
  testWidgets(
    'loading follows real restoration and never delays a ready game',
    (tester) async {
      final repository = DeferredSave();
      final vm = PackViewModel(saveRepository: repository);
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        RareRollApp(connectToAdmin: false, viewModel: vm),
      );
      expect(find.byType(GameLoadingScreen), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(find.byKey(const ValueKey('start-game')), findsNothing);
      expect(repository.writes, 0);
      repository.pending.complete(PackGame().toJson()..['coins'] = 42);
      await tester.pumpAndSettle();
      expect(find.byType(GameLoadingScreen), findsNothing);
      expect(find.byKey(const ValueKey('start-game')), findsOneWidget);
      expect(vm.coins, 42);
      expect(vm.packTotal, 1);
      expect(vm.packsOpened, 0);
      expect(repository.writes, 0);
    },
  );

  testWidgets(
    'unreadable startup save exits loading with original recovery notice',
    (tester) async {
      final repository = DeferredSave();
      final vm = PackViewModel(saveRepository: repository);
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        RareRollApp(connectToAdmin: false, viewModel: vm),
      );
      repository.pending.completeError(const FormatException('Unreadable'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('start-game')), findsOneWidget);
      expect(vm.saveBlocked, isTrue);
      expect(find.textContaining('Original data kept'), findsOneWidget);
      expect(repository.writes, 0);
    },
  );

  testWidgets(
    'reduced-motion startup is static while real loading remains pending',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final repository = DeferredSave();
      final vm = PackViewModel(saveRepository: repository);
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        RareRollApp(connectToAdmin: false, viewModel: vm),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(GameLoadingScreen), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(tester.binding.transientCallbackCount, 0);
      repository.pending.complete(null);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('start-game')), findsOneWidget);
    },
  );

  testWidgets(
    'currency retargets during motion and semantics expose the actual balance',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        Widget host(int value, {bool reduced = false}) => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: Scaffold(body: GameCoins(value: value)),
          ),
        );
        await tester.pumpWidget(host(30));
        await tester.pumpWidget(host(100));
        await tester.pump(const Duration(milliseconds: 60));
        final intermediate = tester
            .widget<Text>(find.byKey(const ValueKey('coin-balance')))
            .data!;
        expect(intermediate, isNot('30 coins'));
        expect(intermediate, isNot('100 coins'));
        expect(
          tester.getSemantics(find.byType(GameCoins)).getSemanticsData().label,
          '100 coins',
        );
        await tester.pumpWidget(host(250));
        await tester.pumpAndSettle();
        expect(find.text('250 coins'), findsOneWidget);
        await tester.pumpWidget(host(1000, reduced: true));
        expect(find.text('1K coins'), findsOneWidget);
        expect(find.bySemanticsLabel('1000 coins'), findsOneWidget);
        expect(tester.binding.transientCallbackCount, 0);
      } finally {
        semantics.dispose();
      }
    },
  );
}
