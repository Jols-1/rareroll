import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rareroll/features/pack_opening/models/game_catalog.dart';
import 'package:rareroll/features/pack_opening/models/pack_game.dart';
import 'package:rareroll/features/pack_opening/models/upgrade_catalog.dart';
import 'package:rareroll/features/pack_opening/services/catalog_repository.dart';
import 'package:rareroll/features/pack_opening/services/catalog_storage.dart';
import 'package:rareroll/features/pack_opening/services/catalog_storage_native.dart';
import 'package:rareroll/features/pack_opening/services/save_repository.dart';
import 'package:rareroll/features/pack_opening/view_models/pack_view_model.dart';

Map<String, dynamic> copy(Map<String, dynamic> value) =>
    jsonDecode(jsonEncode(value)) as Map<String, dynamic>;
Map<String, dynamic> release([int version = 4, int price = 32]) {
  final catalog = GameCatalog.starter().toJson();
  (catalog['packs'] as List)[1]['price'] = price;
  return {
    'version': version,
    'publishedAt': '2026-12-03T00:00:00Z',
    'catalog': catalog,
  };
}

http.Response jsonResponse(Object? value) => http.Response(
  jsonEncode(value),
  200,
  headers: {'content-type': 'application/json'},
);

class MemoryCatalogStorage implements CatalogStorage {
  final data = <String, Uint8List>{};
  int writes = 0;
  int? failAt;
  bool failAfterWrite = false;
  @override
  Future<Uint8List?> read(String key) async => data[key];
  @override
  Future<void> write(String key, Uint8List bytes) async {
    final fail = ++writes == failAt;
    if (fail && !failAfterWrite) {
      throw const FileSystemException('Injected failure');
    }
    data[key] = Uint8List.fromList(bytes);
    if (fail) {
      throw const FileSystemException('Injected interruption after commit');
    }
  }

  @override
  Future<int> get size async =>
      data.values.fold<int>(0, (sum, bytes) => sum + bytes.length);
}

class MemorySaveRepository implements SaveRepository {
  MemorySaveRepository([this.state]);
  Map<String, dynamic>? state;
  int writes = 0;
  @override
  Future<Map<String, dynamic>?> load() async =>
      state == null ? null : SaveRepository.migrate(copy(state!));
  @override
  Future<void> save(Map<String, dynamic> value) async {
    state = copy(value);
    writes++;
  }

  @override
  Future<void> clear() async {
    state = null;
  }
}

CatalogRepository repository(
  MemoryCatalogStorage storage,
  Object? Function() value, {
  int? budget,
}) {
  final repo = CatalogRepository(
    storage: storage,
    maxCacheBytes: budget ?? 64 * 1024 * 1024,
    client: MockClient((_) async => jsonResponse(value())),
  );
  addTearDown(repo.close);
  return repo;
}

void main() {
  test(
    'upgrade contracts survive cached offline restart and historical rollback',
    () async {
      final storage = MemoryCatalogStorage();
      final current = release();
      current['catalog']['upgrades'] = UpgradeCatalog.defaultJson();
      current['catalog']['prestige'] = {
        'schemaVersion': 1,
        'firstStage': 60,
        'stageIncrease': 30,
        'coinBonus': .07,
        'tapBonus': .06,
        'specialChanceBonus': .002,
        'maxSpecialChanceBonus': .2,
      };
      final repo = repository(storage, () => current);
      final snapshot = await repo.synchronize();
      final game = PackGame(catalog: snapshot.catalog);
      game.loadFromJson({...game.toJson(), 'coins': 100000});
      expect(game.buyUpgrade('legacy_tap', 10), true);
      expect(game.buyUpgrade('workshop_tap_percent', 1), true);
      final save = SaveRepository.migrate({
        'saveVersion': SaveRepository.currentSaveVersion,
        ...game.toJson(),
      });
      final offline = repository(
        storage,
        () => throw const SocketException('offline'),
      );
      final cached = (await offline.cached(reference: snapshot.reference))!;
      expect(cached.catalog.upgradeConfig, isNotNull);
      expect(cached.catalog.prestige.firstStage, 60);
      expect(cached.catalog.prestige.coinBonus, .07);
      final restored = PackGame(catalog: cached.catalog)..loadFromJson(save);
      expect(restored.tapStrength, game.tapStrength);
      expect(restored.coins, game.coins);
      expect(restored.upgrades.level('legacy_tap'), 10);
      expect(restored.upgrades.level('workshop_tap_percent'), 1);
      expect(restored.effectiveTapPower, game.effectiveTapPower);
      final rollback = PackGame(catalog: GameCatalog.starter())
        ..loadFromJson(restored.toJson());
      expect(rollback.tapStrength, restored.tapStrength);
      expect(rollback.upgrades.level('workshop_tap_percent'), 1);
      expect(rollback.coins, restored.coins);
    },
  );
  testWidgets(
    'staged spawn catalog activates after paid FIFO finishes without replacing partial progress',
    (tester) async {
      final storage = MemoryCatalogStorage();
      var current = release();
      final repo = repository(storage, () => current);
      final original = await repo.synchronize();
      final save = MemorySaveRepository({
        'catalogRef': original.reference,
        'coins': 71,
        'activePack': {'packId': 'beginner', 'progress': 7},
        'purchaseQueue': [
          {'packId': 'basic', 'count': 1},
        ],
      });
      final vm = PackViewModel(repository: repo, saveRepository: save);
      addTearDown(vm.dispose);
      await vm.loadSave();
      current = release(5);
      for (final pack in current['catalog']['packs']) {
        pack['spawnWeight'] = pack['id'] == 'legendary' ? 1 : 0;
      }
      await vm.synchronizeCatalog();
      expect(vm.progress, 7);
      expect(vm.activePack!.id, 'beginner');
      while (vm.canTap) {
        vm.tapPack();
      }
      await tester.pump(const Duration(seconds: 3));
      expect(vm.activePack!.id, 'basic');
      expect(vm.coins, 71);
      await vm.forceSave();
      expect(save.state!['catalogRef']['version'], 4);
      while (vm.canTap) {
        vm.tapPack();
      }
      await tester.pump(const Duration(seconds: 4));
      expect(vm.activePack!.id, 'legendary');
      expect(vm.progress, 0);
      expect(vm.packsOpened, 2);
      expect(vm.coins, 71);
      await vm.forceSave();
      expect(save.state!['catalogRef']['version'], 5);
      expect(
        (await repo.cached(reference: original.reference))!.catalog.version,
        4,
      );
    },
  );
  TestWidgetsFlutterBinding.ensureInitialized();

  final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAAGUlEQVR4nGPw64n+TwlmGDVg1IBRA4aLAQD2GDQfYwF09wAAAABJRU5ErkJggg==',
  );
  final imageHash = sha256.convert(png).toString();
  final imageId = '${imageHash.substring(0, 32)}.png';
  final imageMetadata = {
    'path': '$imageId/$imageHash',
    'sha256': imageHash,
    'bytes': png.length,
    'mime': 'image/png',
  };

  test(
    'world-only background is verified, cached and restored offline',
    () async {
      final storage = MemoryCatalogStorage();
      var online = true, downloads = 0;
      final document = release();
      final worlds = jsonDecode(
        File('test/features/pack_opening/world_contract_fixture.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>;
      worlds['worlds'][1]['background'] = '/art.php?id=$imageId';
      document['catalog']['worlds'] = worlds;
      final repo = CatalogRepository(
        storage: storage,
        client: MockClient((request) async {
          if (!online) throw const SocketException('offline');
          if (request.url.path.endsWith('rr_catalog_v1')) {
            return jsonResponse(document);
          }
          if (request.url.path.endsWith('rr_asset_v1')) {
            return jsonResponse(imageMetadata);
          }
          downloads++;
          return http.Response.bytes(
            png,
            200,
            headers: {'content-type': 'image/png'},
          );
        }),
      );
      addTearDown(repo.close);
      final loaded = await repo.synchronize();
      expect(loaded.catalog.worlds.at(25).imageBytes, png);
      expect(loaded.catalog.cards.every((c) => c.imageBytes == null), true);
      online = false;
      final cached = await repo.cached(reference: loaded.reference);
      expect(cached!.catalog.worlds.at(25).imageBytes, png);
      expect(downloads, 1);
      storage.data['asset-$imageHash'] = Uint8List.fromList([1, 2]);
      await expectLater(
        repo.cached(reference: loaded.reference),
        throwsFormatException,
      );
    },
  );
  test('published artwork resolves directly, verifies and reopens without network access', () async {
    final storage = MemoryCatalogStorage();
    var online = true;
    var downloads = 0;
    final document = release()
      ..['catalog']['cards'][0]['art'] = '/art.php?id=$imageId';
    final repo = CatalogRepository(
      storage: storage,
      client: MockClient((request) async {
        if (!online) throw const SocketException('offline');
        expect(request.headers['apikey'], startsWith('sb_publishable_'));
        expect(request.url.host, 'bimbaptpquotgbrlooze.supabase.co');
        if (request.url.path.endsWith('rr_catalog_v1')) {
          return jsonResponse(document);
        }
        if (request.url.path.endsWith('rr_asset_v1')) {
          return jsonResponse(imageMetadata);
        }
        expect(
          request.url.path,
          '/storage/v1/object/rr-art/$imageId/$imageHash',
        );
        downloads++;
        return http.Response.bytes(
          png,
          200,
          headers: {'content-type': 'image/png'},
        );
      }),
    );
    addTearDown(repo.close);
    final loaded = await repo.synchronize();
    expect(loaded.catalog.cards.first.imageBytes, png);
    expect(loaded.catalog.cards.first.imageUri!.queryParameters['id'], imageId);
    online = false;
    expect(
      (await repo.cached(reference: loaded.reference))!
          .catalog
          .cards
          .first
          .imageBytes,
      png,
    );
    expect(downloads, 1);
    storage.data['asset-$imageHash'] = Uint8List.fromList([1, 2]);
    await expectLater(
      repo.cached(reference: loaded.reference),
      throwsFormatException,
    );
    online = true;
    await repo.synchronize();
    expect(downloads, 2);
    expect((await repo.cached())!.catalog.cards.first.imageBytes, png);
  });

  for (final fault in ['private', 'digest', 'mime', 'path', 'not-image']) {
    test('artwork $fault failure leaves previous release active', () async {
      final storage = MemoryCatalogStorage();
      var withImage = false;
      final repo = CatalogRepository(
        storage: storage,
        client: MockClient((request) async {
          if (request.url.path.endsWith('rr_catalog_v1')) {
            final data = release(withImage ? 5 : 4);
            if (withImage) {
              data['catalog']['cards'][0]['art'] = '/art.php?id=$imageId';
            }
            return jsonResponse(data);
          }
          if (request.url.path.endsWith('rr_asset_v1')) {
            if (fault == 'private') return jsonResponse(null);
            final metadata = Map<String, dynamic>.from(imageMetadata);
            if (fault == 'path') metadata['path'] = '../elsewhere';
            if (fault == 'not-image') {
              metadata['sha256'] = sha256.convert([1, 2]).toString();
              metadata['path'] = '$imageId/${metadata['sha256']}';
              metadata['bytes'] = 2;
            }
            return jsonResponse(metadata);
          }
          return http.Response.bytes(
            fault == 'digest' || fault == 'not-image' ? [1, 2] : png,
            200,
            headers: {
              'content-type': fault == 'mime' ? 'text/html' : 'image/png',
            },
          );
        }),
      );
      addTearDown(repo.close);
      await repo.synchronize();
      withImage = true;
      await expectLater(repo.synchronize(), throwsA(isA<Exception>()));
      expect((await repo.cached())!.catalog.version, 4);
    });
  }

  test('published initial release is exactly the current Flutter catalog', () {
    final actual = jsonDecode(
      File('docs/qa/phase65d/published_catalog.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(actual['version'], 4);
    expect(
      CatalogRepository.digest(actual['catalog']),
      CatalogRepository.digest(GameCatalog.starter().toJson()),
    );
    expect(
      (actual['catalog']['cards'] as List).any((c) => c['id'] == 'ulol123'),
      false,
    );
  });

  test(
    'complete release reopens offline and canonical object ordering is stable',
    () async {
      final storage = MemoryCatalogStorage();
      final repo = repository(storage, release);
      final snapshot = await repo.synchronize();
      final offline = CatalogRepository(
        storage: storage,
        client: MockClient((_) async => throw const SocketException('offline')),
      );
      addTearDown(offline.close);
      final restored = await offline.cached(reference: snapshot.reference);
      expect(restored!.catalog.toJson(), GameCatalog.starter().toJson());
      expect((await offline.cached())!.catalog.version, 4);
      expect(
        CatalogRepository.digest({'a': 84, 'b': 0.5}),
        CatalogRepository.digest({'b': .5, 'a': 84.0}),
      );
    },
  );

  for (final after in [false, true]) {
    for (var step = 1; step <= 3; step++) {
      test(
        'interruption ${after ? 'after' : 'before'} activation write $step retains complete state',
        () async {
          final storage = MemoryCatalogStorage();
          var current = release();
          final repo = repository(storage, () => current);
          final original = await repo.synchronize();
          storage.failAt = storage.writes + step;
          storage.failAfterWrite = after;
          current = release(5, 39);
          await expectLater(
            repo.synchronize(),
            throwsA(isA<FileSystemException>()),
          );
          final recovered = (await repo.cached())!;
          expect(recovered.catalog.version, after && step == 3 ? 5 : 4);
          expect(
            recovered.catalog.pack('basic')!.price,
            recovered.catalog.version == 4 ? 32 : 39,
          );
          expect(
            (await repo.cached(reference: original.reference))!.catalog.version,
            4,
          );
        },
      );
    }
  }

  test('damaged latest pointer or manifest falls back to previous slot without deleting either release', () async {
    final storage = MemoryCatalogStorage();
    var current = release();
    final repo = repository(storage, () => current);
    final old = await repo.synchronize();
    current = release(5, 39);
    final next = await repo.synchronize();
    final key = 'release-5-${next.reference['digest']}';
    final bytes = storage.data[key]!;
    storage.data[key] = Uint8List.fromList([0]);
    expect((await repo.cached())!.catalog.version, 4);
    await expectLater(
      repo.cached(reference: next.reference),
      throwsFormatException,
    );
    storage.data[key] = bytes;
    storage.data['active-0'] = Uint8List.fromList([0]);
    expect((await repo.cached())!.catalog.version, 4);
    expect((await repo.cached(reference: next.reference))!.catalog.version, 5);
    expect((await repo.cached(reference: old.reference))!.catalog.version, 4);
  });

  test(
    'same version different bytes, lower version and removed IDs are rejected',
    () async {
      final storage = MemoryCatalogStorage();
      var current = release();
      final repo = repository(storage, () => current);
      await repo.synchronize();
      for (final bad in [
        release(4, 99),
        release(3),
        release(5)..['catalog']['cards'].removeAt(1),
      ]) {
        current = bad;
        await expectLater(repo.synchronize(), throwsFormatException);
        expect((await repo.cached())!.catalog.version, 4);
      }
    },
  );

  test(
    'malformed JSON, schema and HTML leave cached configuration usable',
    () async {
      final storage = MemoryCatalogStorage();
      var response = jsonResponse(release());
      final repo = CatalogRepository(
        storage: storage,
        client: MockClient((_) async => response),
      );
      addTearDown(repo.close);
      await repo.synchronize();
      for (final bad in [
        http.Response('<html>challenge</html>', 200),
        jsonResponse({'catalog': {}}),
        http.Response('{}', 503),
      ]) {
        response = bad;
        await expectLater(repo.synchronize(), throwsFormatException);
        expect((await repo.cached())!.catalog.version, 4);
      }
    },
  );

  test(
    'full storage rejects candidate without deleting referenced snapshots',
    () async {
      final storage = MemoryCatalogStorage();
      final original = repository(storage, release);
      final pinned = await original.synchronize();
      final limited = repository(
        storage,
        () => release(5),
        budget: await storage.size + 1,
      );
      await expectLater(limited.synchronize(), throwsFormatException);
      expect(
        (await limited.cached(reference: pinned.reference))!.catalog.version,
        4,
      );
    },
  );

  test('concurrent refreshes coalesce and disposal cannot activate a pending response', () async {
    final storage = MemoryCatalogStorage();
    final pending = Completer<http.Response>();
    var requests = 0;
    final repo = CatalogRepository(
      storage: storage,
      client: MockClient((_) {
        requests++;
        return pending.future;
      }),
    );
    final first = repo.synchronize();
    final second = repo.synchronize();
    final assertion = expectLater(first, throwsA(isA<Exception>()));
    expect(identical(first, second), true);
    repo.close();
    pending.complete(jsonResponse(release()));
    await assertion;
    expect(requests, 1);
    expect(storage.data.keys.where((k) => k.startsWith('active-')), isEmpty);
  });

  test('timeout does not activate a response that arrives later', () async {
    final storage = MemoryCatalogStorage();
    final pending = Completer<http.Response>();
    final repo = CatalogRepository(
      storage: storage,
      timeout: const Duration(milliseconds: 10),
      client: MockClient((_) => pending.future),
    );
    addTearDown(repo.close);
    await expectLater(repo.synchronize(), throwsA(isA<TimeoutException>()));
    pending.complete(jsonResponse(release()));
    await Future<void>.delayed(Duration.zero);
    expect(await repo.cached(), isNull);
  });

  test('cache cannot be reused by a different project or endpoint', () async {
    final storage = MemoryCatalogStorage();
    final repo = repository(storage, release);
    final snapshot = await repo.synchronize();
    final other = CatalogRepository(
      storage: storage,
      endpoint: Uri.parse('https://other.test/catalog.php'),
    );
    addTearDown(other.close);
    await expectLater(
      other.cached(reference: snapshot.reference),
      throwsFormatException,
    );
    expect(await other.cached(), isNull);
  });

  test(
    'flushed native files replace atomically and reopen with original bytes',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'rareroll-catalog-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final storage = FileCatalogStorage(directory);
      await storage.write('active-0', Uint8List.fromList([1, 2]));
      await storage.write('active-0', Uint8List.fromList([3, 4]));
      expect(await FileCatalogStorage(directory).read('active-0'), [3, 4]);
      await expectLater(storage.read('../outside'), throwsFormatException);
    },
  );

  test('fresh startup is usable before a network request completes; buying pins bundled rules', () async {
    final storage = MemoryCatalogStorage();
    final pending = Completer<http.Response>();
    final repo = CatalogRepository(
      storage: storage,
      client: MockClient((_) => pending.future),
    );
    final save = MemorySaveRepository();
    final vm = PackViewModel(repository: repo, saveRepository: save);
    addTearDown(vm.dispose);
    await vm.loadSave();
    final requiredBefore = vm.tapsRequired;
    final refresh = vm.synchronizeCatalog();
    expect(vm.canTap, true);
    vm.buyPack('beginner');
    vm.tapPack();
    await vm.forceSave();
    pending.complete(
      jsonResponse(release(4)..['catalog']['packs'][0]['tapsRequired'] = 20),
    );
    await refresh;
    expect(vm.tapsRequired, requiredBefore);
    expect(vm.progress, 1);
    expect(vm.coins, 30);
    expect(save.state!['catalogRef']['version'], 0);
    expect(vm.catalogStatus, contains('after paid packs'));
  });

  test('paid FIFO queue keeps purchase-time catalog across updates and offline restart', () async {
    final storage = MemoryCatalogStorage();
    var current = release();
    final repo = repository(storage, () => current);
    final old = await repo.synchronize();
    final game = PackGame()
      ..loadFromJson({
        'coins': 10,
        'activePack': {'packId': 'beginner', 'progress': 1},
        'purchaseQueue': [
          {'packId': 'beginner', 'count': 1},
        ],
      });
    final state = game.toJson()..['catalogRef'] = old.reference;
    final original = copy(state);
    current = release(5)..['catalog']['packs'][0]['tapsRequired'] = 20;
    await repo.synchronize();
    final save = MemorySaveRepository(state);
    final vm = PackViewModel(repository: repo, saveRepository: save);
    addTearDown(vm.dispose);
    await vm.loadSave();
    expect(vm.tapsRequired, 10);
    expect(vm.progress, 1);
    expect(vm.packTotal, 2);
    expect(vm.coins, 10);
    expect(save.state, original);
    expect(save.writes, 0);
    await vm.forceSave();
    expect(save.state!['catalogRef'], old.reference);
  });

  test(
    'a compatible cached update applies at launch when no paid packs remain',
    () async {
      final storage = MemoryCatalogStorage();
      var current = release();
      final repo = repository(storage, () => current);
      final old = await repo.synchronize();
      current = release(5, 39);
      await repo.synchronize();
      final state = PackGame().toJson()
        ..['activePack'] = null
        ..['coins'] = 71
        ..['catalogRef'] = old.reference;
      final save = MemorySaveRepository(state);
      final vm = PackViewModel(repository: repo, saveRepository: save);
      addTearDown(vm.dispose);
      await vm.loadSave();
      expect(vm.coins, 71);
      expect(vm.packs[1].price, 39);
      await vm.forceSave();
      expect(save.state!['catalogRef']['version'], 5);
      expect((await repo.cached(reference: old.reference))!.catalog.version, 4);
    },
  );

  for (final version in [1, 2, 3]) {
    test(
      'supported save v$version restores offline without transaction replay',
      () async {
        final storage = MemoryCatalogStorage();
        final repo = repository(
          storage,
          () => throw const SocketException('offline'),
        );
        final game = PackGame()
          ..buyPack('beginner')
          ..tap();
        final state = game.toJson()..['saveVersion'] = version;
        final original = copy(state);
        final save = MemorySaveRepository(state);
        final vm = PackViewModel(repository: repo, saveRepository: save);
        addTearDown(vm.dispose);
        await vm.loadSave();
        expect(vm.saveBlocked, false);
        expect(vm.coins, 30);
        expect(vm.progress, 1);
        expect(vm.packTotal, 1);
        expect(save.state, original);
        expect(save.writes, 0);
      },
    );
  }

  test('missing pinned snapshot blocks saves and recovers after exact snapshot is retrieved', () async {
    final storage = MemoryCatalogStorage();
    final repo = repository(storage, release);
    final snapshot = await repo.synchronize();
    storage.data.remove('release-4-${snapshot.reference['digest']}');
    final state =
        (PackGame()
              ..buyPack('beginner')
              ..tap())
            .toJson()
          ..['catalogRef'] = snapshot.reference;
    final original = copy(state);
    final save = MemorySaveRepository(state);
    final vm = PackViewModel(repository: repo, saveRepository: save);
    addTearDown(vm.dispose);
    await vm.loadSave();
    expect(vm.saveBlocked, true);
    await vm.forceSave();
    expect(save.writes, 0);
    await vm.synchronizeCatalog();
    expect(vm.saveBlocked, false);
    expect(vm.progress, 1);
    expect(vm.coins, 30);
    expect(save.state, original);
  });

  for (final state in [
    PackGame().toJson()..['ownedCards'] = {'remote_only': 2},
    PackGame().toJson()..['saveVersion'] = 99,
  ]) {
    test('unrecoverable or newer save remains byte-equivalent and is never replaced', () async {
      final storage = MemoryCatalogStorage();
      final repo = repository(storage, release);
      final original = copy(state);
      final save = MemorySaveRepository(copy(state));
      final vm = PackViewModel(repository: repo, saveRepository: save);
      addTearDown(vm.dispose);
      await vm.loadSave();
      await vm.synchronizeCatalog();
      await vm.forceSave();
      expect(vm.saveBlocked, true);
      expect(save.writes, 0);
      expect(save.state, original);
    });
  }
}
