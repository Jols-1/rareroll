/// Helper Card definitions and player helper state.
class HelperDefinition {
  const HelperDefinition({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
  });

  final String id;
  final String name;
  final String description;
  final String icon; // Material icon name hint for the UI

  /// Shared by actual passive calculations and Special Card benefit previews.
  double effectAtLevel(int level) => switch (id) {
    'swift_hand' || 'clockwork_owl' => 0.25 * level,
    'golden_dealer' || 'pack_whisperer' => 0.10 * level,
    _ => 0,
  };

  static const swiftHand = HelperDefinition(
    id: 'swift_hand',
    name: 'Swift Hand',
    description: '+25% manual tap progress per level',
    icon: 'back_hand',
  );
  static const clockworkOwl = HelperDefinition(
    id: 'clockwork_owl',
    name: 'Clockwork Owl',
    description: '+25% auto-tapper speed per level',
    icon: 'schedule',
  );
  static const goldenDealer = HelperDefinition(
    id: 'golden_dealer',
    name: 'Golden Dealer',
    description: '+10% coins when selling per level',
    icon: 'paid',
  );
  static const packWhisperer = HelperDefinition(
    id: 'pack_whisperer',
    name: 'Pack Whisperer',
    description: '-10% required opening progress per level',
    icon: 'auto_awesome',
  );

  static const all = [swiftHand, clockworkOwl, goldenDealer, packWhisperer];

  static HelperDefinition? find(String id) {
    for (final h in all) {
      if (h.id == id) return h;
    }
    return null;
  }
}

/// Tracks which helpers the player owns and their levels.
class HelperInventory {
  final Map<String, int> _levels = {};

  static const maxLevel = 5;

  int level(String helperId) => _levels[helperId] ?? 0;
  bool has(String helperId) => (_levels[helperId] ?? 0) > 0;
  bool isMaxed(String helperId) => (_levels[helperId] ?? 0) >= maxLevel;

  /// Award or upgrade a helper. Returns true if state changed.
  bool award(String helperId) {
    if (HelperDefinition.find(helperId) == null) return false;
    final current = _levels[helperId] ?? 0;
    if (current >= maxLevel) return false;
    _levels[helperId] = current + 1;
    return true;
  }

  /// +25% per level for Swift Hand.
  double get manualTapBonus =>
      HelperDefinition.swiftHand.effectAtLevel(level('swift_hand'));

  /// +25% per level for Clockwork Owl.
  double get autoSpeedBonus =>
      HelperDefinition.clockworkOwl.effectAtLevel(level('clockwork_owl'));

  /// +10% per level for Golden Dealer.
  double get saleBonus =>
      HelperDefinition.goldenDealer.effectAtLevel(level('golden_dealer'));

  /// -10% per level for Pack Whisperer (capped so requirement >= 1).
  double get progressReduction =>
      HelperDefinition.packWhisperer.effectAtLevel(level('pack_whisperer'));

  Map<String, int> toJson() => Map.from(_levels);

  void loadFrom(Map<String, int> data) {
    _levels.clear();
    for (final entry in data.entries) {
      if (HelperDefinition.find(entry.key) != null &&
          entry.value > 0 &&
          entry.value <= maxLevel) {
        _levels[entry.key] = entry.value;
      }
    }
  }

  List<String> get ownedHelperIds => HelperDefinition.all
      .where((h) => has(h.id))
      .map((h) => h.id)
      .toList(growable: false);
}
