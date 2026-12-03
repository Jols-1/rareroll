import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/theme/game_motion.dart';
import '../../../../core/theme/game_tokens.dart';
import '../../models/card_definition.dart';
import '../../models/opening_sequence.dart';
import 'collectible_card.dart';
import 'game_motion_widgets.dart';
import 'game_audio_scope.dart';
import '../../services/game_audio.dart';
import 'pixel_art.dart';
import 'rarity_reveal.dart';
import '../../view_models/pack_view_model.dart';

/// Latest-opening flight and live-inventory pile; never owns game actions.
/// Rapid openings replace the current flight with the newest result immediately.
class TableCardReveal extends StatefulWidget {
  const TableCardReveal({
    super.key,
    required this.cards,
    required this.stackCards,
    required this.unsoldCardCount,
    required this.event,
    required this.center,
    required this.corner,
    required this.cardWidth,
    required this.onInspect,
    this.packTierId = 'beginner',
    required this.openingEvents,
    this.revealConfigurations = const {},
  });
  final List<CardDefinition> cards;
  final List<CardDefinition> stackCards;
  final int unsoldCardCount;
  final int event;
  final Offset center, corner;
  final double cardWidth;
  final VoidCallback onInspect;
  final String packTierId;
  final ValueListenable<OpeningPresentation?> openingEvents;
  final Map<String, RarityReveal> revealConfigurations;
  @override
  State<TableCardReveal> createState() => _TableCardRevealState();
}

class _TableCardRevealState extends State<TableCardReveal>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, value: 1)
    ..addListener(_revealAudio)
    ..addStatusListener(_status);
  bool _flipPlayed = false, _stackPlayed = false;

  void _revealAudio() {
    if (_active.isEmpty || !_visibleScreen) return;
    if (_flipPlayed && _stackPlayed) return;
    final config = _active.first.config;
    final elapsed = _clock.value * _clock.duration!.inMilliseconds;
    final travel =
        (elapsed / config.duration.inMilliseconds - config.anticipation) /
        (1 - config.anticipation);
    if (!_flipPlayed && travel >= 0) {
      _flipPlayed = true;
      GameAudioScope.of(context)?.play(GameSound.flip);
    }
    if (!_stackPlayed &&
        travel >= GameMotion.settle &&
        widget.unsoldCardCount > 0) {
      _stackPlayed = true;
      GameAudioScope.of(context)?.play(GameSound.stack);
    }
  }

  List<Widget> _faces = const [];
  late List<Widget> _stackFaces = _buildFaces(widget.stackCards);
  bool _keepPile = false;
  bool _visibleScreen = true, _showWrapper = false;
  String _wrapperTier = 'beginner';
  List<_RevealEntry> _active = const [];
  // One lightweight entry per catalog card. Repeated eligible rewards coalesce
  // with an exact count, rather than an unbounded queue of animations/widgets.
  final _pending = <String, _RevealEntry>{};
  @override
  void initState() {
    super.initState();
    widget.openingEvents.addListener(_opening);
  }

  void _opening() {
    final event = widget.openingEvents.value;
    if (!mounted) return;
    if (event == null) {
      _pending.clear();
      _active = const [];
      _faces = const [];
      _clock.stop();
      _clock.value = 1;
      setState(() {});
      return;
    }
    if (!GameMotion.enabled(context) || !_visibleScreen) return;
    _wrapperTier = event.packTierId;
    _keepPile = widget.unsoldCardCount > 0;
    for (var i = 0; i < event.cards.length; i++) {
      final card = event.cards[i];
      final config = RarityReveal.forCard(card, widget.revealConfigurations);
      if (!config.eligible(event.firstDiscoveries[i])) continue;
      final queued = _pending[card.id];
      if (queued != null) {
        queued.count++;
      } else {
        _pending[card.id] = _RevealEntry(card, config);
      }
    }
    if (!_clock.isAnimating && _visibleScreen) _next(wrapper: true);
  }

  void _next({bool wrapper = false}) {
    if (!_visibleScreen || !GameMotion.enabled(context)) return;
    final keys = _pending.keys.take(5).toList(growable: false);
    setState(() {
      _active = [for (final key in keys) _pending.remove(key)!];
      _faces = _buildFaces(
        _active.map((entry) => entry.card).toList(growable: false),
      );
      _showWrapper = wrapper;
    });
    _clock.duration = _duration;
    _flipPlayed = _stackPlayed = false;
    _clock.forward(from: 0);
  }

  void _status(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    _active = const [];
    _faces = const [];
    if (_pending.isNotEmpty && _visibleScreen && GameMotion.enabled(context)) {
      _next();
    }
  }

  List<Widget> _buildFaces(List<CardDefinition> cards) => cards
      .take(5)
      .map(
        (card) => RepaintBoundary(
          child: MediaQuery.withNoTextScaling(
            child: SizedBox(
              width: 180,
              height: 260,
              child: CollectibleCard(card: card),
            ),
          ),
        ),
      )
      .toList(growable: false);
  int get _visible => _active.length;
  int get _pileVisible => math.min(widget.stackCards.length, 2);
  Duration get _duration {
    var ms = OpeningSequence.impact.inMilliseconds;
    for (var i = 0; i < _active.length; i++) {
      ms = math.max(
        ms,
        _active[i].config.duration.inMilliseconds +
            OpeningSequence.stagger.inMilliseconds * i,
      );
    }
    return Duration(milliseconds: ms);
  }

  @override
  void didUpdateWidget(TableCardReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.openingEvents != widget.openingEvents) {
      oldWidget.openingEvents.removeListener(_opening);
      widget.openingEvents.addListener(_opening);
    }
    if (!listEquals(oldWidget.stackCards, widget.stackCards)) {
      _stackFaces = _buildFaces(widget.stackCards);
    }
    // Sales remove their presentation immediately, even during a flight.
    if (widget.event == oldWidget.event &&
        widget.unsoldCardCount < oldWidget.unsoldCardCount) {
      _clock.stop();
      _active = const [];
      _faces = const [];
      _pending.removeWhere((_, entry) => !entry.config.always);
      _clock.value = 1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visibleScreen = TickerMode.valuesOf(context).enabled;
    if (!GameMotion.enabled(context) || !_visibleScreen) {
      _clock.stop();
      _active = const [];
      _faces = const [];
      _pending.clear();
      _clock.value = 1;
    } else if (_pending.isNotEmpty && !_clock.isAnimating) {
      _next();
    }
  }

  @override
  void dispose() {
    widget.openingEvents.removeListener(_opening);
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.cards.isEmpty && widget.stackCards.isEmpty) {
      return const SizedBox.shrink();
    }
    return AnimatedBuilder(
      animation: _clock,
      builder: (context, _) => Stack(
        clipBehavior: Clip.none,
        children: [
          if (!_clock.isCompleted && _active.isNotEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: CustomPaint(
                    painter: _RarityPainter(
                      _clock.value,
                      _duration,
                      _active,
                      widget.center,
                      widget.cardWidth,
                    ),
                  ),
                ),
              ),
            ),
          if (!_clock.isCompleted) _wrapper(),
          if (_clock.isCompleted || _keepPile || _active.isEmpty)
            _settledPile(),
          if (!_clock.isCompleted)
            for (var i = 0; i < _visible; i++) _card(i),
        ],
      ),
    );
  }

  Widget _wrapper() {
    if (!_showWrapper) return const SizedBox.shrink();
    final t =
        (_clock.value *
                _duration.inMilliseconds /
                GameMotion.impact.inMilliseconds)
            .clamp(0.0, 1.0);
    if (t >= 1) return const SizedBox.shrink();
    final width = widget.cardWidth / .95;
    return Positioned(
      left: widget.center.dx - width / 2,
      top: widget.center.dy - width * 1.5 / 2,
      width: width,
      height: width * 1.5,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: Opacity(
            opacity: 1 - t,
            child: Stack(
              children: [
                for (final upper in [false, true])
                  Transform.translate(
                    offset: Offset(
                      upper ? -12 * t : 6 * t,
                      upper ? -30 * t : 14 * t,
                    ),
                    child: Transform.rotate(
                      angle: (upper ? -.16 : .08) * t,
                      child: ClipRect(
                        clipper: _WrapperClip(upper),
                        child: PixelArt(
                          packTierId: _wrapperTier,
                          openingProgress: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _settledPile() {
    if (widget.unsoldCardCount == 0 || _pileVisible == 0) {
      return const SizedBox.shrink();
    }
    const width = 64.0, height = width * 1.45, padding = 6.0;
    final spread = _pileVisible > 1 ? 14.0 : 0.0;
    final bounds = Rect.fromLTWH(
      widget.corner.dx - width / 2 - spread - padding,
      widget.corner.dy - height / 2 - padding - (_pileVisible > 1 ? 6 : 0),
      width + spread + padding * 2,
      height + spread + padding * 2,
    );
    return Positioned.fromRect(
      rect: bounds,
      child: GamePress(
        child: Semantics(
          button: true,
          onTap: widget.onInspect,
          excludeSemantics: true,
          label:
              'View finds, ${widget.unsoldCardCount} ${widget.unsoldCardCount == 1 ? 'card' : 'cards'}',
          child: TextButton(
            key: const ValueKey('reveal-stack'),
            onPressed: widget.onInspect,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              overlayColor: GameTokens.paper.withValues(alpha: .12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: ExcludeSemantics(
              child: SizedBox.expand(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (var i = 0; i < _pileVisible; i++)
                      _card(i, origin: bounds.topLeft, settled: true),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(int i, {Offset origin = Offset.zero, bool settled = false}) {
    final ms = _clock.value * _duration.inMilliseconds;
    final raw = settled
        ? 1.0
        : ((ms - i * GameMotion.dealStagger.inMilliseconds) /
                  _active[i].config.duration.inMilliseconds)
              .clamp(0.0, 1.0);
    final anticipation = settled ? .12 : _active[i].config.anticipation;
    if (raw < anticipation) return const SizedBox.shrink();
    final t = settled
        ? 1.0
        : ((raw - anticipation) / (1 - anticipation)).clamp(0.0, 1.0);
    final flight = Curves.easeInOutCubic.transform(
      ((t - .48) / .52).clamp(0.0, 1.0),
    );
    final back = _pileVisible > 1 && i == 0;
    final destination =
        widget.corner + (back ? const Offset(-14, -6) : Offset.zero);
    final landing = math.sin(
      ((t - GameMotion.settle) / (1 - GameMotion.settle)).clamp(0.0, 1.0) *
          math.pi,
    );
    final position =
        Offset.lerp(widget.center, destination, flight)! -
        origin +
        Offset(0, landing * 2);
    final width =
        (widget.cardWidth + (64 - widget.cardWidth) * flight) *
        (1 + landing * .035);
    final flip = Curves.easeOutCubic.transform((t / .25).clamp(0.0, 1.0));
    return Positioned(
      key: ValueKey('table-card-$i'),
      left: position.dx - width / 2,
      top: position.dy - width * 1.45 / 2,
      width: width,
      height: width * 1.45,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .001)
              ..rotateY((1 - flip) * math.pi),
            child: Transform.rotate(
              angle: flight * (back ? -.18 : -.07),
              child: flip < .5
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        color: GameTokens.hud,
                        border: Border.all(color: GameTokens.gold, width: 3),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.style,
                          color: GameTokens.gold,
                          size: 36,
                        ),
                      ),
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        FittedBox(
                          fit: BoxFit.fill,
                          child: settled ? _stackFaces[i] : _faces[i],
                        ),
                        if (!settled && _active[i].config.border > 0)
                          DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: _active[i].config.color(_active[i].card),
                                width: _active[i].config.border,
                              ),
                            ),
                          ),
                        if (!settled && _active[i].count > 1)
                          Align(
                            alignment: Alignment.bottomRight,
                            child: ColoredBox(
                              color: GameTokens.outline,
                              child: Text(
                                ' ×${_active[i].count} ',
                                style: GameTokens.action.copyWith(
                                  color: GameTokens.paper,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WrapperClip extends CustomClipper<Rect> {
  const _WrapperClip(this.upper);
  final bool upper;
  @override
  Rect getClip(Size size) => upper
      ? Rect.fromLTWH(0, 0, size.width, size.height * .22)
      : Rect.fromLTWH(0, size.height * .22, size.width, size.height * .78);
  @override
  bool shouldReclip(_WrapperClip oldClipper) => oldClipper.upper != upper;
}

class _RevealEntry {
  _RevealEntry(this.card, this.config);
  final CardDefinition card;
  final RarityReveal config;
  int count = 1;
}

/// One shared pixel renderer with a global 24-particle ceiling. No live blur.
class _RarityPainter extends CustomPainter {
  _RarityPainter(
    this.time,
    this.duration,
    this.entries,
    this.center,
    this.width,
  );
  final double time, width;
  final Duration duration;
  final List<_RevealEntry> entries;
  final Offset center;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    var remaining = 24;
    final backdrop = entries.fold<double>(
      0,
      (max, entry) => math.max(max, entry.config.backdrop),
    );
    if (backdrop > 0) {
      p.color = GameTokens.outline.withValues(
        alpha: backdrop * math.sin(time * math.pi),
      );
      canvas.drawRect(Offset.zero & size, p);
    }
    for (var index = 0; index < entries.length; index++) {
      final entry = entries[index], config = entries[index].config;
      final t =
          ((time * duration.inMilliseconds -
                      index * GameMotion.dealStagger.inMilliseconds) /
                  config.duration.inMilliseconds)
              .clamp(0.0, 1.0);
      if (t == 0 || t >= 1) continue;
      final phase = ((t - config.anticipation) / (1 - config.anticipation))
          .clamp(0.0, 1.0);
      final intensity = math.sin(phase * math.pi);
      final color = config.color(entry.card);
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      for (var ring = 0; ring < 3; ring++) {
        p.color = color.withValues(alpha: config.glow * intensity / (ring + 1));
        canvas.drawRect(
          Rect.fromCenter(
            center: center,
            width: width + ring * 8,
            height: width * 1.45 + ring * 8,
          ),
          p,
        );
      }
      p.style = PaintingStyle.fill;
      final count = math.min(remaining, config.particles);
      remaining -= count;
      for (var i = 0; i < count; i++) {
        final angle = i * math.pi * 2 / math.max(1, count) + index * .3;
        final radius =
            width * .55 +
            phase * (config.pattern == RevealPattern.rays ? 80 : 35);
        final point =
            center + Offset(math.cos(angle), math.sin(angle)) * radius;
        p.color = (i.isEven ? color : GameTokens.paper).withValues(
          alpha: intensity * .85,
        );
        if (config.pattern == RevealPattern.rays) {
          p.strokeWidth = 3;
          canvas.drawLine(
            point,
            point + Offset(math.cos(angle), math.sin(angle)) * (12 * intensity),
            p,
          );
          canvas.drawRect(
            Rect.fromCenter(center: point, width: 4, height: 4),
            p,
          );
        } else {
          canvas.drawRect(
            Rect.fromCenter(center: point, width: i.isEven ? 4 : 2, height: 4),
            p,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_RarityPainter old) =>
      time != old.time ||
      entries != old.entries ||
      center != old.center ||
      width != old.width;
}
