import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Versioned local save/load using shared_preferences with JSON.
class SaveRepository {
  SaveRepository({SharedPreferencesAsync? prefs})
      : _prefs = prefs ?? SharedPreferencesAsync();
  final SharedPreferencesAsync _prefs;

  static const _key = 'rareroll_save';
  static const currentSaveVersion = 2;

  Future<Map<String, dynamic>?> load() async {
    final raw = await _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final data = jsonDecode(raw);
      if (data is! Map<String, dynamic>) return null;
      return _migrate(data);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(Map<String, dynamic> state) async {
    state['saveVersion'] = currentSaveVersion;
    state['lastSavedAt'] = DateTime.now().toIso8601String();
    await _prefs.setString(_key, jsonEncode(state));
  }

  Future<void> clear() async {
    await _prefs.remove(_key);
  }

  /// Migrate older save versions to current.
  Map<String, dynamic>? _migrate(Map<String, dynamic> data) {
    final version = data['saveVersion'] as int? ?? 1;
    if (version > currentSaveVersion) return null; // future save, skip

    // v1 -> v2: add helpers and autoTapperLevel fields
    if (version < 2) {
      data['helpers'] = <String, dynamic>{};
      data['autoTapperLevel'] ??= 0;
      data['saveVersion'] = 2;
    }

    return data;
  }
}
