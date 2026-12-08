import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/core/theme/rare_roll_theme.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';
import 'package:rareroll/features/pack_opening/views/rebirth_screen.dart';

import 'rebirth_test.dart' show MemorySave, eligible;

void main() {
  testWidgets(
    'phone rebirth explains exact scope, cancels and commits only after confirmation',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = MemorySave();
      final vm = PackViewModel(game: eligible(), saveRepository: repo);
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: RareRollTheme.dark,
          home: RebirthScreen(viewModel: vm),
        ),
      );
      expect(find.text('Stage 50 / 50 required'), findsOneWidget);
      expect(find.text('Yours to keep'), findsOneWidget);
      final button = find.byKey(const ValueKey('begin-rebirth'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(vm.rebirthProgress.count, 0);
      await tester.tap(find.text('Keep this run'));
      await tester.pumpAndSettle();
      expect(repo.writes, 0);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm-rebirth')));
      await tester.pumpAndSettle();
      expect(vm.rebirthProgress.count, 1);
      expect(repo.data!['rebirth']['count'], 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'Stage 49 has no enabled rebirth action at 320px and large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final vm = PackViewModel(
        game: eligible(stage: 49),
        saveRepository: MemorySave(),
      );
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: RareRollTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: RebirthScreen(viewModel: vm),
        ),
      );
      final button = find.byKey(const ValueKey('begin-rebirth'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Confirm rebirth'), findsNothing);
      expect(vm.rebirthProgress.count, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
