import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rareroll/app.dart';
import 'package:rareroll/features/pack_opening/views/widgets/card_reveal.dart';

void main() {
  const packKey = ValueKey('pack-button');

  Future<void> press(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> play(WidgetTester tester) async {
    await tester.pumpWidget(const RareRollApp(connectToAdmin: false));
    await press(tester, find.text('PLAY'));
  }

  Future<void> buy(WidgetTester tester) async {
    await press(tester, find.byKey(const ValueKey('browse-packs')));
    await press(tester, find.byKey(const ValueKey('buy-beginner')));
    expect(find.text('PACK SHOP'), findsOneWidget);
    expect(find.text('20 coins'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('buy-beginner')))
          .onPressed,
      isNotNull,
    );
    await press(tester, find.byKey(const ValueKey('return-to-pack')));
    await tester.ensureVisible(find.byKey(packKey));
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byKey(const ValueKey('tap-bar')));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
  }

  String coins(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const ValueKey('coin-balance'))).data!;

  testWidgets(
    'tap bar opens the whole stack without selection or extra charges',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await play(tester);
      await press(tester, find.byKey(const ValueKey('browse-packs')));
      for (var i = 0; i < 3; i++) {
        await press(tester, find.byKey(const ValueKey('buy-beginner')));
        expect(find.text('PACK SHOP'), findsOneWidget);
        expect(find.text('In stack: ${i + 1}'), findsOneWidget);
      }
      expect(find.text('0 coins'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('buy-beginner')))
            .onPressed,
        isNull,
      );
      await press(tester, find.byKey(const ValueKey('return-to-pack')));
      for (var i = 0; i < 3; i++) {
        expect(find.byKey(packKey), findsOneWidget);
        expect(
          find.text('${3 - i} ${i == 2 ? 'pack' : 'packs'} in stack'),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('open-stored-beginner')),
          findsNothing,
        );
        await open(tester);
        expect(coins(tester), '0 coins');
        expect(
          tester.widget<CardReveal>(find.byType(CardReveal)).packNumber,
          i + 1,
        );
      }
      expect(find.byKey(const ValueKey('open-stored-beginner')), findsNothing);
      expect(find.byKey(packKey), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('tap-bar')))
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'buy, tap, reveal, sell and paid repeat with no free replacement',
    (tester) async {
      await play(tester);
      expect(coins(tester), '30 coins');
      expect(find.byKey(packKey), findsNothing);
      await buy(tester);
      expect(coins(tester), '20 coins');
      for (var i = 0; i < 9; i++) {
        await tester.tap(find.byKey(packKey));
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(find.text('9 / 10'), findsOneWidget);
      expect(find.text('1 tap to open'), findsOneWidget);
      expect(tester.widget<CardReveal>(find.byType(CardReveal)).card, isNull);
      await tester.tap(find.byKey(packKey));
      await tester.pumpAndSettle();
      final reveal = tester.widget<CardReveal>(find.byType(CardReveal));
      expect(reveal.packNumber, 1);
      expect(reveal.card, isNotNull);
      expect(find.byKey(packKey), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(coins(tester), '20 coins');
      final card = reveal.card!;
      await press(tester, find.byKey(ValueKey('sell-${card.id}')));
      expect(coins(tester), '${20 + card.saleValue} coins');
      expect(find.byKey(ValueKey('sell-${card.id}')), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('sell-all')))
            .onPressed,
        isNull,
      );
      await press(tester, find.byKey(const ValueKey('buy-same')));
      expect(coins(tester), '${10 + card.saleValue} coins');
      expect(find.byKey(packKey), findsOneWidget);
      await open(tester);
      expect(tester.widget<CardReveal>(find.byType(CardReveal)).packNumber, 2);
      expect(find.byKey(packKey), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('shop and menu preserve paid progress while buying extra packs', (
    tester,
  ) async {
    await play(tester);
    await buy(tester);
    await tester.tap(find.byKey(packKey));
    await tester.pumpAndSettle();
    await press(tester, find.byKey(const ValueKey('browse-packs')));
    expect(find.text('20 coins'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('buy-beginner')))
          .onPressed,
      isNotNull,
    );
    await press(tester, find.byKey(const ValueKey('buy-beginner')));
    expect(find.text('In stack: 2'), findsOneWidget);
    for (final id in ['basic', 'advanced', 'premium', 'legendary']) {
      expect(
        tester.widget<FilledButton>(find.byKey(ValueKey('buy-$id'))).onPressed,
        isNull,
      );
    }
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1 / 10'), findsOneWidget);
    await press(tester, find.byTooltip('Back to menu'));
    await press(tester, find.text('PLAY'));
    expect(find.text('1 / 10'), findsOneWidget);
    expect(coins(tester), '10 coins');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'spending all starting coins disables repeat and shop until a sale',
    (tester) async {
      await play(tester);
      await buy(tester);
      for (var i = 0; i < 3; i++) {
        await open(tester);
        if (i < 2) {
          await press(tester, find.byKey(const ValueKey('buy-same')));
        }
      }
      expect(coins(tester), '0 coins');
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('buy-same')))
            .onPressed,
        isNull,
      );
      await press(tester, find.byKey(const ValueKey('browse-packs')));
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('buy-beginner')))
            .onPressed,
        isNull,
      );
      expect(find.text('Need 10 more coins'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await press(tester, find.byKey(const ValueKey('sell-all')));
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('buy-same')))
            .onPressed,
        isNotNull,
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('sell-all')))
            .onPressed,
        isNull,
      );
      await press(tester, find.byKey(const ValueKey('buy-same')));
      expect(find.byKey(packKey), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('mouse and keyboard open the purchased pack', (tester) async {
    await play(tester);
    await buy(tester);
    final bar = find.byKey(const ValueKey('tap-bar'));
    final barPosition = tester.getRect(bar);
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(bar), barPosition);
    await tester.tap(bar);
    await tester.pumpAndSettle();
    expect(find.text('1 / 10'), findsOneWidget);
    await tester.ensureVisible(find.byKey(packKey));
    await tester.pumpAndSettle();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.down(tester.getCenter(find.byKey(packKey)));
    await mouse.up();
    await tester.pumpAndSettle();
    expect(find.text('2 / 10'), findsOneWidget);
    Focus.of(
      tester.element(
        find.descendant(of: bar, matching: find.byType(Text)).first,
      ),
    ).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('3 / 10'), findsOneWidget);
    expect(coins(tester), '20 coins');
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
    const Size(1440, 900),
  ]) {
    testWidgets('shop, paid opening and selling fit $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await play(tester);
      await buy(tester);
      await open(tester);
      await press(tester, find.byKey(const ValueKey('sell-all')));
      await press(tester, find.byKey(const ValueKey('buy-same')));
      expect(find.byKey(packKey), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('large text and reduced motion support the full paid loop', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await play(tester);
    await buy(tester);
    await open(tester);
    await press(tester, find.byKey(const ValueKey('sell-all')));
    await press(tester, find.byKey(const ValueKey('buy-same')));
    expect(find.byKey(packKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
