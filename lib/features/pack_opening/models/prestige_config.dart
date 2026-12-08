import 'stage_config.dart';
import 'upgrade_catalog.dart';

/// Optional V1 rules. Earned bonuses are saved, never recomputed from new rules.
class PrestigeConfig {
  const PrestigeConfig({
    this.firstStage = 50,
    this.stageIncrease = 25,
    this.coinBonus = .05,
    this.tapBonus = .05,
    this.specialChanceBonus = .001,
    this.maxSpecialChanceBonus = .25,
  });
  final int firstStage, stageIncrease;
  final double coinBonus, tapBonus, specialChanceBonus, maxSpecialChanceBonus;
  static const maxRebirths = 1000000;
  int requiredStage(int count) =>
      (firstStage + count * stageIncrease).clamp(1, StageConfig.maxStage);
  factory PrestigeConfig.fromJson(Object? raw) {
    final d = UpgradeCatalog.object(raw);
    UpgradeCatalog.keys(d, [
      'schemaVersion',
      'firstStage',
      'stageIncrease',
      'coinBonus',
      'tapBonus',
      'specialChanceBonus',
      'maxSpecialChanceBonus',
    ]);
    if (d['schemaVersion'] != 1) {
      throw const FormatException('Invalid prestige schema.');
    }
    final result = PrestigeConfig(
      firstStage: UpgradeCatalog.integer(
        d['firstStage'],
        2,
        StageConfig.maxStage,
      ),
      stageIncrease: UpgradeCatalog.integer(
        d['stageIncrease'],
        0,
        StageConfig.maxStage,
      ),
      coinBonus: UpgradeCatalog.number(d['coinBonus'], 0, 1),
      tapBonus: UpgradeCatalog.number(d['tapBonus'], 0, 1),
      specialChanceBonus: UpgradeCatalog.number(d['specialChanceBonus'], 0, 1),
      maxSpecialChanceBonus: UpgradeCatalog.number(
        d['maxSpecialChanceBonus'],
        0,
        1,
      ),
    );
    if (result.specialChanceBonus > result.maxSpecialChanceBonus) {
      throw const FormatException('Prestige chance increment exceeds its cap.');
    }
    return result;
  }
  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'firstStage': firstStage,
    'stageIncrease': stageIncrease,
    'coinBonus': coinBonus,
    'tapBonus': tapBonus,
    'specialChanceBonus': specialChanceBonus,
    'maxSpecialChanceBonus': maxSpecialChanceBonus,
  };
}

class RebirthProgress {
  const RebirthProgress({
    this.count = 0,
    this.coins = 0,
    this.taps = 0,
    this.special = 0,
  });
  final int count;
  final double coins, taps, special;
  // Avoid repeated 0.05 additions drifting below whole-power thresholds.
  static double _sum(double a, double b) =>
      double.parse((a + b).toStringAsPrecision(15));
  RebirthProgress earn(PrestigeConfig config) => RebirthProgress(
    count: count + 1,
    coins: _sum(coins, config.coinBonus),
    taps: _sum(taps, config.tapBonus),
    // Lowering a later cap never removes an already earned bonus.
    special: _sum(special, config.specialChanceBonus).clamp(
      special,
      special > config.maxSpecialChanceBonus
          ? special
          : config.maxSpecialChanceBonus,
    ),
  );
  factory RebirthProgress.fromJson(Object? raw) {
    if (raw == null) return const RebirthProgress();
    final d = UpgradeCatalog.object(raw);
    UpgradeCatalog.keys(d, ['count', 'coins', 'taps', 'special']);
    return RebirthProgress(
      count: UpgradeCatalog.integer(d['count'], 0, PrestigeConfig.maxRebirths),
      coins: UpgradeCatalog.number(
        d['coins'],
        0,
        PrestigeConfig.maxRebirths.toDouble(),
      ),
      taps: UpgradeCatalog.number(
        d['taps'],
        0,
        PrestigeConfig.maxRebirths.toDouble(),
      ),
      special: UpgradeCatalog.number(d['special'], 0, 1),
    );
  }
  Map<String, dynamic> toJson() => {
    'count': count,
    'coins': coins,
    'taps': taps,
    'special': special,
  };
}
