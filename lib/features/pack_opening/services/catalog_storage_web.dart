import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import 'catalog_storage.dart';

// Phone-sized browser previews use the same snapshot protocol with browser storage.
Future<CatalogStorage> openCatalogStorage(String namespace) async =>
    PreviewCatalogStorage(namespace);

class PreviewCatalogStorage implements CatalogStorage {
  PreviewCatalogStorage(String namespace)
    : _prefix = 'rareroll_catalog_v1-$namespace-';
  final String _prefix;
  final _preferences = SharedPreferencesAsync();

  @override
  Future<Uint8List?> read(String key) async {
    final value = await _preferences.getString('$_prefix$key');
    return value == null ? null : base64Decode(value);
  }

  @override
  Future<void> write(String key, Uint8List bytes) =>
      _preferences.setString('$_prefix$key', base64Encode(bytes));

  @override
  Future<int> get size async {
    var total = 0;
    for (final key in await _preferences.getKeys()) {
      if (key.startsWith(_prefix)) {
        total += (await _preferences.getString(key))?.length ?? 0;
      }
    }
    return total;
  }
}
