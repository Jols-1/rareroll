import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Versioned local save/load using shared_preferences with JSON.
class SaveRepository {
  SaveRepository({SharedPreferencesAsync? prefs})
    : _prefs = prefs ?? SharedPreferencesAsync();
  final SharedPreferencesAsync _prefs;

  static const _key = 'rareroll_save';
  static const currentSaveVersion = 8;

  Future<Map<String, dynamic>?> load() async {
    final raw = await _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return null;
    final data = jsonDecode(raw);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid save');
    }
    return migrate(data);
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
  static Map<String, dynamic> migrate(Map<String, dynamic> data) {
    final version = data['saveVersion'] as int? ?? 1;
    if (version > currentSaveVersion) {
      throw const FormatException('Newer save version');
    }

    // v1 -> v2: add helpers and autoTapperLevel fields
    if (version < 2) {
      data['helpers'] ??= <String, dynamic>{};
      data['autoTapperLevel'] ??= 0;
      data['saveVersion'] = 2;
    }

    if (version < 3) {
      data['automation'] ??= <String, dynamic>{};
      data['reducedMotion'] ??= false;
      data['saveVersion'] = 3;
    }

    if (version < 4) {
      // Paid active progress/FIFO and retired automation fields stay intact.
      data['spawnLoop'] = 1;
      data['saveVersion'] = 4;
    }
    if (version < 5) {
      data['stage'] = 1;
      data['stageProgress'] = 0;
      data['rewardedThroughStage'] = 0;
      data.remove('stageContract');
      data['saveVersion'] = 5;
    }
    if (version < 6) {
      // The model materializes frozen legacy offers once, preserving old power.
      data.remove('upgradeState');
      data['saveVersion'] = 6;
    }
    if (version < 7) {
      data.remove('rebirth');
      data['saveVersion'] = 7;
    }
    if (version < 8) {
      data.remove('worldDiscoveries');
      data['saveVersion'] = 8;
    }
    return data;
  }
}
