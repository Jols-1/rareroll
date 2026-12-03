import 'dart:async';

import 'package:flutter/services.dart';

/// Optional fire-and-forget feedback. No gameplay awaits a platform response.
/// A monotonic clock bounds rapid bursts; automatic work never vibrates.
class HapticLimiter {
  HapticLimiter({this.elapsed, Future<void> Function()? impact})
    : _impact = impact ?? HapticFeedback.lightImpact;
  final Duration Function()? elapsed;
  final Future<void> Function() _impact;
  final Stopwatch _clock = Stopwatch()..start();
  Duration? _last;
  bool _inFlight = false;
  void pulse() {
    final now = elapsed?.call() ?? _clock.elapsed;
    if (_inFlight ||
        (_last != null && now - _last! < const Duration(milliseconds: 80))) {
      return;
    }
    _last = now;
    _inFlight = true;
    unawaited(
      Future<void>.sync(_impact)
          .catchError((Object _) {})
          .whenComplete(() => _inFlight = false),
    );
  }
}
