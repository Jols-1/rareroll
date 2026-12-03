import 'package:flutter/material.dart';

import '../../models/card_definition.dart';
import '../../models/opening_sequence.dart';

enum RevealPattern { sparks, rays }

/// Shared visual policy. Catalog colors stay authoritative; future tiers can
/// provide an independent entry without a second animation implementation.
class RarityReveal {
  const RarityReveal({
    this.always = false,
    this.particles = 4,
    this.glow = .08,
    this.border = 0,
    this.backdrop = 0,
    this.duration = OpeningSequence.standard,
    this.pattern = RevealPattern.sparks,
    this.anticipation = .12,
    this.soundAsset,
  });
  final bool always;
  final int particles;
  final double glow, border, backdrop, anticipation;
  final Duration duration;
  final RevealPattern pattern;
  final String? soundAsset;
  bool eligible(bool firstDiscovery) => always || firstDiscovery;
  Color color(CardDefinition card) => Color(card.rarity.color);
  static const standard = RarityReveal();
  static const epic = RarityReveal(
    always: true,
    particles: 16,
    glow: .32,
    border: 2,
    backdrop: .10,
    duration: OpeningSequence.epic,
  );
  static const legendary = RarityReveal(
    always: true,
    particles: 24,
    glow: .6,
    border: 3,
    backdrop: .22,
    duration: OpeningSequence.legendary,
    pattern: RevealPattern.rays,
    anticipation: .25,
  );
  static const defaults = {
    'common': standard,
    'uncommon': standard,
    'rare': standard,
    'epic': epic,
    'legendary': legendary,
  };
  static RarityReveal forCard(
    CardDefinition card, [
    Map<String, RarityReveal> overrides = const {},
  ]) => overrides[card.rarity.id] ?? defaults[card.rarity.id] ?? epic;
}
