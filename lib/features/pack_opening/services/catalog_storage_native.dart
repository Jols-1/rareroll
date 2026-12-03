import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'catalog_storage.dart';

Future<CatalogStorage> openCatalogStorage(String namespace) async {
  final support = await getApplicationSupportDirectory();
  return FileCatalogStorage(
    Directory('${support.path}/rareroll_catalog_v1/$namespace'),
  );
}

/// Immutable snapshots and blobs survive cache eviction by the operating system.
class FileCatalogStorage implements CatalogStorage {
  FileCatalogStorage(this.directory);
  final Directory directory;

  File _file(String key) {
    if (!RegExp(r'^[a-z0-9-]+$').hasMatch(key)) {
      throw const FormatException('Invalid cache key.');
    }
    return File('${directory.path}/$key');
  }

  @override
  Future<Uint8List?> read(String key) async {
    final file = _file(key);
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<void> write(String key, Uint8List bytes) async {
    await directory.create(recursive: true);
    final target = _file(key);
    final temporary = File('${target.path}.tmp');
    await temporary.writeAsBytes(bytes, flush: true);
    await temporary.rename(target.path);
  }

  @override
  Future<int> get size async {
    if (!await directory.exists()) return 0;
    var total = 0;
    await for (final file in directory.list(followLinks: false)) {
      if (file is File) total += await file.length();
    }
    return total;
  }
}
