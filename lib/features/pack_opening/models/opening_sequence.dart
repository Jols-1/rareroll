import 'card_definition.dart';

/// Shared reveal schedule. The controller advances gameplay without depending
/// on animation completion callbacks, visibility, or a mounted widget.
abstract final class OpeningSequence {
  static const impact = Duration(milliseconds: 180);
  static const standard = Duration(milliseconds: 820);
  static const epic = Duration(milliseconds: 1100);
  static const legendary = Duration(milliseconds: 1450);
  static const stagger = Duration(milliseconds: 110);

  static Duration duration(List<CardDefinition> cards, List<bool> first) {
    final unique = <String, Duration>{};
    for (var i = 0; i < cards.length; i++) {
      final rarity = cards[i].rarity.id;
      final ordinary = const ['common', 'uncommon', 'rare'].contains(rarity);
      if (!ordinary || first[i]) {
        unique[cards[i].id] = rarity == 'legendary'
            ? legendary
            : ordinary
            ? standard
            : epic;
      }
    }
    final entries = unique.values.toList();
    var total = 0;
    for (var start = 0; start < entries.length; start += 5) {
      var batch = impact.inMilliseconds;
      for (var i = start; i < entries.length && i < start + 5; i++) {
        final end =
            entries[i].inMilliseconds + (i - start) * stagger.inMilliseconds;
        if (end > batch) batch = end;
      }
      total += batch;
    }
    return Duration(milliseconds: total == 0 ? impact.inMilliseconds : total);
  }
}
