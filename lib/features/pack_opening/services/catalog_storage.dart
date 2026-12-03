import 'dart:typed_data';

import 'catalog_storage_web.dart'
    if (dart.library.io) 'catalog_storage_native.dart'
    as platform;

/// App-owned configuration blobs. A completed write replaces one key atomically.
abstract interface class CatalogStorage {
  Future<Uint8List?> read(String key);
  Future<void> write(String key, Uint8List bytes);
  Future<int> get size;
}

Future<CatalogStorage> openCatalogStorage(String namespace) =>
    platform.openCatalogStorage(namespace);
