import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rareroll/features/pack_opening/models/game_catalog.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/services/card_generator.dart';
import 'package:rareroll/features/pack_opening/services/catalog_repository.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';
import 'package:rareroll/features/pack_opening/views/collection_screen.dart';
import 'package:rareroll/features/pack_opening/views/widgets/card_reveal.dart';

import 'test_catalog.dart';

class FixedRandom implements Random {
  FixedRandom(this.roll, {this.maximum = false});
  final double roll;
  final bool maximum;
  @override
  double nextDouble() => roll;
  @override
  int nextInt(int max) => maximum ? max - 1 : 0;
  @override
  bool nextBool() => false;
}

Map<String, dynamic> fixture() => jsonDecode(
  File('test/features/pack_opening/catalog_fixture.json').readAsStringSync(),
) as Map<String, dynamic>;
final endpoint = Uri.parse('http://127.0.0.1:8090/catalog.php');
GameCatalog catalog() {
  final data = fixture();
  data['catalog']['startingCoins'] = 10000;
  return GameCatalog.fromJson(data, endpoint);
}

void finish(PackGame game) {
  final remaining = game.tapsRemaining;
  for (var i = 0; i < remaining; i++) {
    game.tap();
  }
}

void main() {
  test('PHP seed parses with all packs, rarities and original artwork', () {
    final parsed = GameCatalog.fromJson(fixture(), endpoint);
    expect(parsed.packs.length, 5);
    expect(parsed.rarities.length, 5);
    expect(parsed.cards.length, 7);
    expect(parsed.cards.first.assetPath, 'assets/cards/sprout.svg');
    expect(() => parsed.packs.clear(), throwsUnsupportedError);
  });
  for (final maximum in [false, true]) {
    for (final pack in catalog().packs) {
      test(
        '${pack.id} awards inclusive ${maximum ? 'maximum' : 'minimum'} count once',
        () {
          final game = PackGame(
            catalog: catalog(),
            generator: CardGenerator(random: FixedRandom(0, maximum: maximum)),
          );
          stagePack(game, pack.id);
          expect(game.coins, 10000);
          finish(game);
          expect(
            game.lastRewards.length,
            maximum ? pack.maxCards : pack.minCards,
          );
          expect(
            game.ownedCards.values.reduce((a, b) => a + b),
            game.lastRewards.length,
          );
          expect(game.packsOpened, 1);
          expect(game.tap(), isFalse);
          final discoveries = game.discovered;
          final proceeds = game.saleTotal;
          game.sellAll();
          expect(game.coins, 10000 + proceeds);
          expect(game.discovered, discoveries);
          expect(game.ownedCards, isEmpty);
        },
      );
    }
  }
  test(
    'rarity boundaries exclude zero odds and choose within eligible pool',
    () {
      for (final entry in {
        0.0: 'common',
        0.839999: 'common',
        0.84: 'uncommon',
        0.98: 'rare',
        0.999999: 'rare',
      }.entries) {
        final draw = CardGenerator(random: FixedRandom(entry.key)).draw();
        expect(draw.rarity.id, entry.value);
      }
      final last = CardGenerator(random: FixedRandom(0, maximum: true)).draw();
      expect(last.id, 'sleepy_ember');
    },
  );
  for (final invalid in ['odds', 'pool', 'sale', 'art', 'count']) {
    test('rejects invalid $invalid before gameplay', () {
      final data = fixture();
      final raw = data['catalog'];
      switch (invalid) {
        case 'odds':
          raw['packs'][0]['odds']['common'] = 83;
        case 'pool':
          raw['cards'][3]['enabled'] = false;
        case 'sale':
          raw['cards'][0]['saleValue'] = 1;
        case 'art':
          raw['cards'][0]['art'] = 'https://elsewhere.test/a.png';
        case 'count':
          raw['packs'][1]['maxCards'] = 0;
      }
      expect(() => GameCatalog.fromJson(data, endpoint), throwsFormatException);
    });
  }
  test('uploaded images resolve to local admin', () {
    final data = fixture();
    data['catalog']['cards'][0]['art'] = '/art.php?id=${'a' * 32}.png';
    expect(
      GameCatalog.fromJson(data, endpoint).cards.first.imageUri!.host,
      '127.0.0.1',
    );
  });
  test('loads published JSON, then locks catalog after progress', () async {
    var calls = 0;
    final vm = PackViewModel(
      repository: CatalogRepository(
        client: MockClient((request) async {
          calls++;
          expect(request.headers['Accept'], 'application/json');
          return http.Response(
            jsonEncode(fixture()),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    addTearDown(vm.dispose);
    await vm.loadCatalog();
    expect(vm.catalogError, isNull);
    expect(vm.catalogStatus, contains('v1'));
    vm.buyPack('beginner');
    vm.tapPack();
    await vm.loadCatalog();
    expect(calls, 1);
    expect(vm.coins, 30);
    expect(vm.progress, 1);
  });
  for (final status in [200, 404, 500]) {
    test(
      'unavailable or HTML response keeps usable bundled catalog: $status',
      () async {
        final vm = PackViewModel(
          repository: CatalogRepository(
            client: MockClient(
              (_) async => http.Response(
                '<html>challenge</html>',
                status,
                headers: {'content-type': 'text/html'},
              ),
            ),
          ),
        );
        addTearDown(vm.dispose);
        await vm.loadCatalog();
        expect(vm.catalogError, isNotNull);
        expect(vm.isLoading, isFalse);
        expect(vm.canTap, isTrue);
      },
    );
  }
  test(
    'loading blocks purchases and disposal handles pending response',
    () async {
      final pending = Completer<http.Response>();
      final vm = PackViewModel(
        repository: CatalogRepository(
          client: MockClient((_) => pending.future),
        ),
      );
      final loading = vm.loadCatalog();
      expect(vm.buyPack('beginner'), isFalse);
      vm.dispose();
      pending.complete(http.Response('{}', 200));
      await loading;
    },
  );
  testWidgets(
    'all rewards render and collection discoveries survive sales at large text',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final game = PackGame(
        catalog: catalog(),
        generator: CardGenerator(random: FixedRandom(0, maximum: true)),
      );
      stagePack(game, 'legendary');
      finish(game);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CardReveal(
                card: game.lastCard,
                packNumber: 1,
                rewards: game.lastRewards,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sleepy Ember'), findsNWidgets(5));
      expect(tester.takeException(), isNull);
      final vm = PackViewModel(game: game);
      addTearDown(vm.dispose);
      await tester.pumpWidget(
        MaterialApp(home: CollectionScreen(viewModel: vm)),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 / 7 discovered'), findsOneWidget);
      vm.sellAll();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Discovered'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discovered'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('collection-sleepy_ember')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Sleepy Ember'), findsOneWidget);
      expect(vm.discoveredCount, 1);
      expect(vm.ownedCards, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
}
