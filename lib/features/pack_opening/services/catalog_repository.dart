import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../models/card_definition.dart';
import '../models/game_catalog.dart';
import '../models/world_config.dart';
import 'catalog_connection.dart';
import 'catalog_storage.dart';

/// One complete, validated release. Saves pin this reference in their own write.
class CatalogSnapshot {
  const CatalogSnapshot(this.catalog, this.reference, this.document);
  final GameCatalog catalog;
  final Map<String, dynamic> reference;
  final Map<String, dynamic> document;
}

class CatalogRepository {
  CatalogRepository({
    http.Client? client,
    Uri? endpoint,
    // Allow full artwork transfers on mobile connections; gameplay uses cache.
    this.timeout = const Duration(seconds: 30),
    CatalogStorage? storage,
    bool persistent = false,
    this.maxCacheBytes = 64 * 1024 * 1024,
  }) : _client = client ?? http.Client(),
       endpoint = endpoint ?? defaultEndpoint {
    namespace = sha256
        .convert(utf8.encode(this.endpoint.toString()))
        .toString();
    _storage = storage != null
        ? Future.value(storage)
        : persistent
        ? openCatalogStorage(namespace)
        : null;
    _storage?.ignore();
  }

  final http.Client _client;
  final Uri endpoint;
  final Duration timeout;
  final int maxCacheBytes;
  late final String namespace;
  late final Future<CatalogStorage>? _storage;
  Future<CatalogSnapshot>? _syncing;
  bool _closed = false;
  final _requests = <Completer<void>>{};
  final _preserved = <String>{};
  static Uri get defaultEndpoint => CatalogConnection.endpoint;
  bool get _direct =>
      endpoint.origin == CatalogConnection.projectUrl &&
      endpoint.path == '/rest/v1/rpc/rr_catalog_v1';
  bool get persistent => _storage != null;

  static Object? _canonical(Object? value) {
    if (value is Map) {
      final keys = value.keys.cast<String>().toList()..sort();
      return {for (final key in keys) key: _canonical(value[key])};
    }
    if (value is List) return value.map(_canonical).toList();
    if (value is num && value.isFinite && value == value.roundToDouble()) {
      return value.toInt();
    }
    return value;
  }

  static String digest(Object? value) =>
      sha256.convert(utf8.encode(jsonEncode(_canonical(value)))).toString();
  static Uint8List _encode(Object? value) =>
      Uint8List.fromList(utf8.encode(jsonEncode(value)));
  static Map<String, dynamic> _object(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Invalid catalog cache.');
    }
    return value;
  }

  CatalogSnapshot bundled() {
    final catalog = GameCatalog.starter();
    final document = <String, dynamic>{
      'envelope': {'version': 0, 'catalog': catalog.toJson()},
      'assets': <String, dynamic>{},
    };
    return CatalogSnapshot(catalog, {
      'source': namespace,
      'version': 0,
      'digest': digest(document),
    }, document);
  }

  String _snapshotKey(Map<String, dynamic> reference) {
    if (reference['source'] != namespace ||
        reference['version'] is! int ||
        (reference['version'] as int) < 0 ||
        reference['digest'] is! String ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(reference['digest'] as String)) {
      throw const FormatException('Saved catalog reference is unavailable.');
    }
    return 'release-${reference['version']}-${reference['digest']}';
  }

  Future<List<Map<String, dynamic>>> _pointers(CatalogStorage storage) async {
    final result = <Map<String, dynamic>>[];
    for (final key in ['active-0', 'active-1']) {
      try {
        final raw = await storage.read(key);
        if (raw == null) continue;
        final pointer = _object(jsonDecode(utf8.decode(raw)));
        if (pointer['sequence'] is! int ||
            (pointer['sequence'] as int) < 1 ||
            pointer['checksum'] !=
                digest({
                  'sequence': pointer['sequence'],
                  'reference': pointer['reference'],
                })) {
          continue;
        }
        _snapshotKey(_object(pointer['reference']));
        result.add(pointer);
      } on FormatException {
        /* The other committed slot remains recoverable. */
      }
    }
    result.sort(
      (a, b) => (b['sequence'] as int).compareTo(a['sequence'] as int),
    );
    return result;
  }

  Future<CatalogSnapshot?> cached({Map<String, dynamic>? reference}) async {
    if (reference != null) {
      _snapshotKey(reference);
      if (digest(reference) == digest(bundled().reference)) return bundled();
    }
    final future = _storage;
    if (future == null) {
      if (reference != null) {
        throw const FormatException('Saved catalog cache is unavailable.');
      }
      return null;
    }
    final storage = await future;
    if (reference != null) return _readSnapshot(storage, reference);
    for (final pointer in await _pointers(storage)) {
      try {
        return await _readSnapshot(storage, _object(pointer['reference']));
      } on FormatException {
        /* Try the previous complete activation. */
      }
    }
    return null;
  }

  Future<CatalogSnapshot> _readSnapshot(
    CatalogStorage storage,
    Map<String, dynamic> reference,
  ) async {
    final raw = await storage.read(_snapshotKey(reference));
    if (raw == null) {
      throw const FormatException('Saved catalog snapshot is missing.');
    }
    final document = _object(jsonDecode(utf8.decode(raw)));
    if (digest(document) != reference['digest']) {
      throw const FormatException('Catalog integrity check failed.');
    }
    final envelope = _object(document['envelope']);
    if (envelope['version'] != reference['version']) {
      throw const FormatException('Catalog version mismatch.');
    }
    final bytes = <String, Uint8List>{};
    for (final entry in _object(document['assets']).entries) {
      final metadata = _metadata(entry.key, entry.value);
      final image = await storage.read('asset-${metadata['sha256']}');
      if (image == null) {
        throw const FormatException('Saved artwork is missing.');
      }
      _verifyBytes(image, metadata);
      bytes[entry.key] = image;
    }
    final catalog = envelope['version'] == 0
        ? GameCatalog.fromJson({...envelope, 'version': 1}, endpoint)
        : GameCatalog.fromJson(envelope, endpoint);
    for (final uri in [
      ...catalog.cards.map((c) => c.imageUri),
      ...catalog.worlds.worlds.map((w) => w.imageUri),
    ]) {
      if (uri != null && !bytes.containsKey(uri.queryParameters['id'])) {
        throw const FormatException('Catalog artwork manifest is incomplete.');
      }
    }
    return CatalogSnapshot(
      _withArtwork(catalog, bytes, version: envelope['version'] as int),
      reference,
      document,
    );
  }

  static Map<String, dynamic> _metadata(String id, Object? input) {
    final data = _object(input);
    if (!RegExp(r'^[a-f0-9]{32}\.(png|jpg|webp)$').hasMatch(id) ||
        data['sha256'] is! String ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(data['sha256'] as String) ||
        data['path'] != '$id/${data['sha256']}' ||
        data['bytes'] is! int ||
        (data['bytes'] as int) < 1 ||
        (data['bytes'] as int) > 5 * 1024 * 1024 ||
        data['mime'] !=
            {'png': 'image/png', 'jpg': 'image/jpeg', 'webp': 'image/webp'}[id
                .split('.')
                .last]) {
      throw const FormatException('Invalid published artwork metadata.');
    }
    return data;
  }

  static void _verifyBytes(Uint8List bytes, Map<String, dynamic> metadata) {
    if (bytes.length != metadata['bytes'] ||
        sha256.convert(bytes).toString() != metadata['sha256']) {
      throw const FormatException('Artwork integrity check failed.');
    }
    final signatureMatches = switch (metadata['mime']) {
      'image/png' =>
        bytes.length >= 8 &&
            base64Encode(bytes.sublist(0, 8)) == 'iVBORw0KGgo=',
      'image/jpeg' =>
        bytes.length >= 3 &&
            bytes[0] == 255 &&
            bytes[1] == 216 &&
            bytes[2] == 255,
      'image/webp' =>
        bytes.length >= 12 &&
            ascii.decode(bytes.sublist(0, 4), allowInvalid: true) == 'RIFF' &&
            ascii.decode(bytes.sublist(8, 12), allowInvalid: true) == 'WEBP',
      _ => false,
    };
    if (!signatureMatches) {
      throw const FormatException(
        'Artwork format does not match its MIME type.',
      );
    }
  }

  static GameCatalog _withArtwork(
    GameCatalog catalog,
    Map<String, Uint8List> bytes, {
    int? version,
  }) => GameCatalog(
    version: version ?? catalog.version,
    stageConfig: catalog.stageConfig,
    upgradeConfig: catalog.upgradeConfig,
    prestigeConfig: catalog.prestigeConfig,
    worldConfig: catalog.worldConfig == null
        ? null
        : WorldConfig(
            List.unmodifiable(
              catalog.worlds.worlds.map(
                (w) => w.withImage(
                  w.imageUri,
                  w.imageUri == null
                      ? null
                      : bytes[w.imageUri!.queryParameters['id']],
                ),
              ),
            ),
          ),
    startingCoins: catalog.startingCoins,
    rarities: catalog.rarities,
    packs: catalog.packs,
    cards: [
      for (final card in catalog.cards)
        CardDefinition(
          id: card.id,
          name: card.name,
          description: card.description,
          art: card.art,
          saleValue: card.saleValue,
          rarity: card.rarity,
          packIds: card.packIds,
          assetPath: card.assetPath,
          imageUri: card.imageUri,
          imageBytes: card.imageUri == null
              ? null
              : bytes[card.imageUri!.queryParameters['id']],
        ),
    ],
  );

  Future<({Uint8List bytes, String mime})> _get(Uri uri, int limit) async {
    final abort = Completer<void>();
    _requests.add(abort);
    final timer = Timer(timeout, () {
      if (!abort.isCompleted) abort.complete();
    });
    final headers = <String, String>{'Accept': 'application/json'};
    if (_direct && uri.origin == endpoint.origin) {
      headers['apikey'] = CatalogConnection.publishableKey;
      headers['Authorization'] = 'Bearer ${CatalogConnection.publishableKey}';
    }
    Future<({Uint8List bytes, String mime})> receive() async {
      if (_closed) throw const FormatException('Catalog request cancelled.');
      final request =
          http.AbortableRequest('GET', uri, abortTrigger: abort.future)
            ..headers.addAll(headers)
            ..followRedirects = false;
      final response = await _client.send(request);
      if (response.statusCode != 200 || (response.contentLength ?? 0) > limit) {
        await response.stream.listen(null).cancel();
        throw const FormatException('Published configuration is unavailable.');
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response.stream) {
        if (_closed || builder.length + chunk.length > limit) {
          throw const FormatException('Invalid configuration download.');
        }
        builder.add(chunk);
      }
      return (
        bytes: builder.takeBytes(),
        mime: (response.headers['content-type'] ?? '')
            .split(';')
            .first
            .toLowerCase(),
      );
    }

    try {
      return await receive().timeout(timeout);
    } finally {
      timer.cancel();
      _requests.remove(abort);
      if (!abort.isCompleted) abort.complete();
    }
  }

  Future<Map<String, dynamic>> _json(Uri uri) async {
    final response = await _get(uri, 2 * 1024 * 1024);
    if (response.mime != 'application/json') {
      throw const FormatException(
        'The server did not return a valid JSON catalog.',
      );
    }
    return _object(jsonDecode(utf8.decode(response.bytes)));
  }

  /// Network refresh is coalesced and never changes an already running game.
  Future<CatalogSnapshot> synchronize() =>
      _syncing ??= _synchronize().whenComplete(() => _syncing = null);

  Future<CatalogSnapshot> _synchronize() async {
    final envelope = await _json(endpoint);
    final parsed = GameCatalog.fromJson(envelope, endpoint);
    final storage = await _storage;
    final assets = <String, dynamic>{};
    final images = <String, Uint8List>{};
    var releaseBytes = 0;
    for (final uri in [
      ...parsed.cards.map((c) => c.imageUri),
      ...parsed.worlds.worlds.map((w) => w.imageUri),
    ]) {
      if (uri == null || images.containsKey(uri.queryParameters['id'])) {
        continue;
      }
      if (!_direct) {
        if (storage != null) {
          throw const FormatException('Use the approved artwork origin.');
        }
        continue;
      }
      final id = uri.queryParameters['id']!;
      final metadata = _metadata(
        id,
        await _json(
          endpoint.replace(
            path: '/rest/v1/rpc/rr_asset_v1',
            queryParameters: {'p_id': id},
          ),
        ),
      );
      var cachedImage = await storage?.read('asset-${metadata['sha256']}');
      if (cachedImage != null) {
        try {
          _verifyBytes(cachedImage, metadata);
        } on FormatException {
          cachedImage = null;
        }
      }
      final response = cachedImage == null
          ? await _get(
              endpoint.replace(
                path: '/storage/v1/object/rr-art/${metadata['path']}',
                query: '',
              ),
              5 * 1024 * 1024,
            )
          : (bytes: cachedImage, mime: metadata['mime'] as String);
      if (response.mime != metadata['mime']) {
        throw const FormatException('Artwork MIME mismatch.');
      }
      _verifyBytes(response.bytes, metadata);
      releaseBytes += response.bytes.length;
      if (releaseBytes > 20 * 1024 * 1024) {
        throw const FormatException('Artwork release exceeds cache budget.');
      }
      final buffer = await ui.ImmutableBuffer.fromUint8List(response.bytes);
      try {
        final descriptor = await ui.ImageDescriptor.encoded(buffer);
        try {
          if (descriptor.width > 4096 || descriptor.height > 4096) {
            throw const FormatException('Artwork dimensions exceed limits.');
          }
          final codec = await descriptor.instantiateCodec();
          try {
            final frame = await codec.getNextFrame();
            frame.image.dispose();
          } finally {
            codec.dispose();
          }
        } finally {
          descriptor.dispose();
        }
      } finally {
        buffer.dispose();
      }
      assets[id] = metadata;
      images[id] = response.bytes;
    }
    final document = <String, dynamic>{'envelope': envelope, 'assets': assets};
    final reference = <String, dynamic>{
      'source': namespace,
      'version': parsed.version,
      'digest': digest(document),
    };
    final snapshot = CatalogSnapshot(
      _withArtwork(parsed, images),
      reference,
      document,
    );
    if (_closed) throw const FormatException('Catalog request cancelled.');
    if (storage != null) {
      final versionKey = 'version-${parsed.version}';
      final known = await storage.read(versionKey);
      if (known != null && utf8.decode(known) != reference['digest']) {
        throw const FormatException('Immutable release content changed.');
      }
      final old = await cached();
      if (old != null) {
        for (final section in ['cards', 'packs', 'rarities']) {
          final previous = old.catalog.toJson()[section] as List;
          final next = parsed.toJson()[section] as List;
          final ids = next.map((e) => (e as Map)['id']).toSet();
          if (previous.any((e) => !ids.contains((e as Map)['id']))) {
            throw const FormatException('Published catalog IDs were removed.');
          }
        }
      }
      if (old != null && parsed.version < old.catalog.version) {
        throw const FormatException('Stale catalog response.');
      }
      if (old != null && digest(old.reference) == digest(reference)) return old;
      final documentBytes = _encode(document);
      if (await storage.size + documentBytes.length + releaseBytes + 2048 >
          maxCacheBytes) {
        throw const FormatException(
          'Catalog storage is full; previous releases retained.',
        );
      }
      for (final entry in images.entries) {
        if (_closed) throw const FormatException('Catalog request cancelled.');
        await storage.write(
          'asset-${_object(assets[entry.key])['sha256']}',
          entry.value,
        );
      }
      await storage.write(
        versionKey,
        Uint8List.fromList(utf8.encode(reference['digest'] as String)),
      );
      await storage.write(_snapshotKey(reference), documentBytes);
      await _readSnapshot(storage, reference);
      final pointers = await _pointers(storage);
      final sequence = pointers.isEmpty
          ? 1
          : (pointers.first['sequence'] as int) + 1;
      final pointer = <String, dynamic>{
        'sequence': sequence,
        'reference': reference,
      };
      if (_closed) throw const FormatException('Catalog request cancelled.');
      await storage.write(
        'active-${sequence % 2}',
        _encode({...pointer, 'checksum': digest(pointer)}),
      );
    }
    return snapshot;
  }

  Future<void> preserve(CatalogSnapshot snapshot) async {
    final storage = await _storage;
    if (storage == null) return;
    final key = _snapshotKey(snapshot.reference);
    if (_preserved.contains(key)) return;
    if (await storage.read(key) == null) {
      await storage.write(key, _encode(snapshot.document));
    }
    _preserved.add(key);
  }

  Future<GameCatalog> load() async => (await synchronize()).catalog;
  void close() {
    _closed = true;
    for (final request in _requests) {
      if (!request.isCompleted) request.complete();
    }
    _client.close();
  }
}
