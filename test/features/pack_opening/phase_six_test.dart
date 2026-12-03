import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/core/theme/rare_roll_theme.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/services/game_haptics.dart';
import 'package:rareroll/features/pack_opening/services/save_repository.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';
import 'package:rareroll/features/pack_opening/views/menu_screen.dart';
import 'package:rareroll/features/pack_opening/views/game_screen.dart';
import 'package:rareroll/features/pack_opening/views/settings_screen.dart';
import 'package:rareroll/features/pack_opening/views/widgets/game_haptic_feedback.dart';

import 'test_catalog.dart';

class _PreferenceSave implements SaveRepository {
  Map<String, dynamic>? state;
  @override
  Future<Map<String, dynamic>?> load() async => state;
  @override
  Future<void> save(Map<String, dynamic> data) async {
    state = data;
  }

  @override
  Future<void> clear() async {
    state = null;
  }
}

void main() {
  test(
    'audio sliders save independently and old saves get safe defaults',
    () async {
      final repo = _PreferenceSave();
      final vm = PackViewModel(saveRepository: repo);
      addTearDown(vm.dispose);
      vm.setMusicVolume(0);
      vm.setEffectsVolume(.8);
      await vm.forceSave();
      final restored = PackViewModel(saveRepository: repo);
      addTearDown(restored.dispose);
      await restored.loadSave();
      expect(restored.musicVolume, 0);
      expect(restored.effectsVolume, .8);
      repo.state!.remove('musicVolume');
      repo.state!.remove('effectsVolume');
      await restored.loadSave();
      expect(restored.musicVolume, PackGame.defaultMusicVolume);
      expect(restored.effectsVolume, PackGame.defaultEffectsVolume);
    },
  );
  testWidgets('automation continues under Settings and stops in background', (
    tester,
  ) async {
    final game = PackGame(catalog: testCatalog(1000))
      ..buyPack('beginner')
      ..buyAutoTapper();
    final vm = PackViewModel(game: game);
    addTearDown(vm.dispose);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: RareRollTheme.dark,
        home: GameScreen(viewModel: vm),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(vm.progress, greaterThanOrEqualTo(1));
    final beforePause = vm.progress;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 5));
    expect(vm.progress, beforePause);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      vm.progress,
      lessThanOrEqualTo(beforePause + 1),
      reason: 'No offline catch-up',
    );
    await tester.pumpWidget(const SizedBox());
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });
  test(
    'saved preferences persist without marking an empty game as progress',
    () async {
      final repo = _PreferenceSave();
      final first = PackViewModel(saveRepository: repo);
      first.setVibrationEnabled(true);
      first.setReducedMotion(true);
      await first.forceSave();
      first.dispose();
      final restored = PackViewModel(saveRepository: repo);
      addTearDown(restored.dispose);
      await restored.loadSave();
      expect(restored.vibrationEnabled, isTrue);
      expect(restored.reducedMotion, isTrue);
      expect(restored.hasProgress, isFalse);
      restored.tapPack();
      expect(restored.hasProgress, isTrue);
      await restored.clearSave();
      expect(restored.hasProgress, isFalse);
      expect(restored.vibrationEnabled, isFalse);
    },
  );
  test(
    'vibration is opt-in, backward compatible and independent of game rules',
    () {
      final game = PackGame(catalog: testCatalog());
      final legacy = game.toJson()..remove('vibrationEnabled');
      game.loadFromJson(legacy);
      expect(game.vibrationEnabled, isFalse);
      expect(game.setVibrationEnabled(true), isTrue);
      final restored = PackGame()..loadFromJson(game.toJson());
      expect(restored.vibrationEnabled, isTrue);
      expect(restored.canTap, isTrue);
      expect(game.canTap, isTrue);
      game.setReducedMotion(true);
      restored.setVibrationEnabled(false);
      for (var i = 0; i < 4; i++) {
        game.tap();
        restored.tap();
      }
      expect(game.progress, restored.progress);
      expect(game.coins, restored.coins);
      expect(game.packTotal, restored.packTotal);
    },
  );

  test(
    'haptics bound rapid input and in-flight requests without blocking',
    () async {
      var now = Duration.zero, calls = 0;
      var pending = Completer<void>();
      final limiter = HapticLimiter(
        elapsed: () => now,
        impact: () {
          calls++;
          return pending.future;
        },
      );
      for (var i = 0; i < 30; i++) {
        limiter.pulse();
      }
      expect(calls, 1);
      now = const Duration(seconds: 2);
      limiter.pulse();
      expect(calls, 1, reason: 'Only one native request may be pending');
      pending.completeError(StateError('Unsupported platform'));
      await Future<void>.delayed(Duration.zero);
      pending = Completer<void>();
      limiter.pulse();
      expect(calls, 2);
      pending.complete();
      await Future<void>.delayed(Duration.zero);
      now += const Duration(milliseconds: 79);
      limiter.pulse();
      expect(calls, 2);
      now += const Duration(milliseconds: 1);
      limiter.pulse();
      expect(calls, 3);
      await Future<void>.delayed(Duration.zero);
    },
  );

  testWidgets(
    'native feedback requests respect opt-in, automation and background',
    (tester) async {
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') calls.add(call);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      final game = PackGame(catalog: testCatalog(1000))
        ..buyPack('beginner')
        ..buyAutoTapper();
      final vm = PackViewModel(game: game);
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: GameHapticFeedback(viewModel: vm, child: const SizedBox()),
        ),
      );
      vm.tapPack();
      await tester.pump();
      expect(calls, isEmpty);
      vm.setVibrationEnabled(true);
      await tester.pump();
      expect(calls, isEmpty);
      vm.tapPack();
      await tester.pump();
      expect(calls.length, 1);
      vm.advanceAutomation(2);
      await tester.pump();
      expect(calls.length, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      vm.tapPack();
      await tester.pump();
      expect(calls.length, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Continue preserves paid progress; New Game requires confirmation',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final game = PackGame(catalog: testCatalog(1000))
        ..buyPack('beginner')
        ..tap();
      final vm = PackViewModel(game: game);
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: RareRollTheme.dark,
          home: MenuScreen(viewModel: vm),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('CONTINUE'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('new-game')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(vm.coins, 1000);
      expect(vm.progress, 1);
      expect(vm.packTotal, 1);
      await tester.tap(find.byKey(const ValueKey('new-game')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm-reset')));
      await tester.pumpAndSettle();
      expect(vm.coins, 1000);
      expect(vm.packTotal, 1);
      expect(vm.progress, 0);
      expect(find.byType(GameScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [
    const Size(320, 568),
    const Size(360, 800),
    const Size(412, 915),
  ]) {
    testWidgets(
      'title and settings fit $size with enlarged text and interrupted routes',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final vm = PackViewModel();
        addTearDown(vm.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: RareRollTheme.dark,
            home: MenuScreen(viewModel: vm),
          ),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Settings'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Settings'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsNothing);
        expect(tester.takeException(), isNull);
        expect(tester.binding.transientCallbackCount, 0);
      },
    );
  }
}
