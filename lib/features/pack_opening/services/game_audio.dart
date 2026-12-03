import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

enum GameSound {
  tap1('tap_1', 75),
  tap2('tap_2', 75),
  tap3('tap_3', 75),
  tap4('tap_4', 75),
  button('button', 80),
  open('open', 340, 1),
  flip('flip', 150, 2),
  stack('stack', 120),
  coin('coin', 300),
  sell('sell', 300),
  upgrade('upgrade', 480),
  discovery('discovery', 430),
  epic('epic', 760, 1),
  legendary('legendary', 1240, 2),
  special('special', 940, 2),
  stageComplete('stage_complete', 1340, 2);

  const GameSound(this.file, this.milliseconds, [this.priority = 0]);
  final String file;
  final int milliseconds;
  final int priority;
}

/// Three reusable effect voices and one looping music player for the whole app.
/// Busy voices drop requests rather than building up a backlog.
class GameAudio {
  final _foley = _EffectVoice();
  final _cards = _EffectVoice();
  final _reward = _EffectVoice();
  final _clock = Stopwatch()..start();
  AudioPlayer? _music;
  bool _foreground = true, _armed = false, _disposed = false, _inGame = false;
  bool _musicBusy = false, _musicDirty = false;
  bool _musicFailed = false;
  String? _loadedTrack;
  double _musicVolume = 0, _effectsVolume = 0;
  int _tap = 0;
  Timer? _coin;

  void arm() {
    if (_armed && !_musicFailed) return;
    _armed = true;
    _musicFailed = false;
    _updateMusic();
  }

  void setScene({required bool inGame}) {
    if (_inGame == inGame) return;
    _inGame = inGame;
    _updateMusic();
  }

  void setVolumes(double music, double effects) {
    if (_musicVolume != music) {
      _musicVolume = music;
      _updateMusic();
    }
    if (_effectsVolume != effects) {
      _effectsVolume = effects;
      _foley.setVolume(effects * .55);
      _cards.setVolume(effects * .35);
      _reward.setVolume(effects * .60);
      if (effects == 0) _coin?.cancel();
    }
  }

  void foreground(bool value) {
    if (_foreground == value) return;
    _foreground = value;
    if (!value) {
      _coin?.cancel();
      _foley.stop();
      _cards.stop();
      _reward.stop();
    }
    _updateMusic();
  }

  bool get _active => _armed && _foreground && !_disposed;

  void tap() {
    play(GameSound.values[_tap]);
    _tap = (_tap + 1) % 4;
  }

  void coinAfterSale() {
    if (!_active || _effectsVolume == 0 || (_coin?.isActive ?? false)) return;
    _coin = Timer(
      const Duration(milliseconds: 115),
      () => play(GameSound.coin),
    );
  }

  void play(GameSound cue) {
    if (!_active || _effectsVolume == 0) return;
    final voice = switch (cue) {
      GameSound.flip || GameSound.stack => _cards,
      GameSound.sell ||
      GameSound.upgrade ||
      GameSound.discovery ||
      GameSound.epic ||
      GameSound.legendary ||
      GameSound.special ||
      GameSound.stageComplete => _reward,
      _ => _foley,
    };
    voice.play(cue, _clock);
  }

  void _updateMusic() {
    if (_disposed) return;
    _musicDirty = true;
    if (!_musicBusy) unawaited(_applyMusic());
  }

  Future<void> _applyMusic() async {
    _musicBusy = true;
    try {
      while (_musicDirty && !_disposed) {
        _musicDirty = false;
        if (!_active || _musicVolume == 0) {
          await _music?.pause();
          continue;
        }
        final player = _music ??= AudioPlayer();
        final track = _inGame ? 'gameplay' : 'main_menu';
        if (_loadedTrack != track) {
          await player.stop();
          await _configureMobilePlayer(player);
          await player.setReleaseMode(ReleaseMode.loop);
          await player.setSource(AssetSource('audio/music/$track.wav'));
          _loadedTrack = track;
        }
        if (_musicDirty || !_active) continue;
        // Even all four players peaking together stay below full scale.
        await player.setVolume(_musicVolume * .55);
        if (!_musicDirty && _active && player.state != PlayerState.playing) {
          await player.resume();
        }
      }
    } catch (error) {
      _musicFailed = true;
      debugPrint('RareRoll music playback unavailable: $error');
    } finally {
      _musicBusy = false;
      if (_disposed) {
        await _disposePlayer(_music);
      } else if (_musicDirty) {
        unawaited(_applyMusic());
      }
    }
  }

  void dispose() {
    _disposed = true;
    _coin?.cancel();
    _foley.dispose();
    _cards.dispose();
    _reward.dispose();
    if (!_musicBusy) unawaited(_disposePlayer(_music));
  }
}

class _EffectVoice {
  AudioPlayer? _player;
  bool _busy = false, _disposed = false, _stop = false;
  int _until = 0, _priority = 0;
  double _volume = 0;
  ({GameSound cue, int expires})? _deferredAccent;

  void play(GameSound cue, Stopwatch clock) {
    if (_disposed) return;
    final now = clock.elapsedMilliseconds;
    if (_busy) {
      // Source setup can briefly overlap the next reveal beat. Retain only a
      // more important accent and expire it before it feels out of sync.
      if (cue.priority > (_deferredAccent?.cue.priority ?? _priority)) {
        _deferredAccent = (cue: cue, expires: now + 180);
      }
      return;
    }
    if (now < _until && cue.priority <= _priority) {
      return;
    }
    _priority = cue.priority;
    _stop = false;
    unawaited(_play(cue, clock));
  }

  Future<void> _play(GameSound cue, Stopwatch clock) async {
    _busy = true;
    try {
      if (_player == null) {
        _player = AudioPlayer();
        await _configureMobilePlayer(_player!);
      }
      final player = _player!;
      await player.stop();
      await player.setSource(AssetSource('audio/sfx/${cue.file}.wav'));
      if (!_disposed && !_stop && _volume > 0) {
        await player.setVolume(_volume);
        if (!_disposed && !_stop && _volume > 0) {
          await player.resume();
          _until = clock.elapsedMilliseconds + cue.milliseconds;
        }
      }
    } catch (error) {
      debugPrint('RareRoll effect playback unavailable: $error');
    } finally {
      _busy = false;
      if (_disposed) {
        await _disposePlayer(_player);
      } else if (_stop) {
        stop();
      } else {
        setVolume(_volume);
        final next = _deferredAccent;
        _deferredAccent = null;
        if (next != null &&
            clock.elapsedMilliseconds < next.expires &&
            _volume > 0) {
          play(next.cue, clock);
        }
      }
    }
  }

  void setVolume(double value) {
    _volume = value;
    if (_busy) return;
    final player = _player;
    if (player != null) unawaited(_ignoreFailure(player.setVolume(value)));
  }

  void stop() {
    _stop = true;
    _deferredAccent = null;
    _until = 0;
    final player = _player;
    if (!_busy && player != null) unawaited(_ignoreFailure(player.stop()));
  }

  void dispose() {
    _disposed = true;
    if (!_busy) unawaited(_disposePlayer(_player));
  }
}

Future<void> _configureMobilePlayer(AudioPlayer player) async {
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    await player.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
    );
  }
}

Future<void> _disposePlayer(AudioPlayer? player) async {
  if (player != null) await _ignoreFailure(player.dispose());
}

Future<void> _ignoreFailure(Future<void> operation) async {
  try {
    await operation;
  } catch (error) {
    debugPrint('RareRoll audio backend unavailable: $error');
  }
}
