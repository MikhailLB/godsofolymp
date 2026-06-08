import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'app_state.dart';

/// Lightweight SFX manager using a round-robin pool of low-latency players,
/// so rapid taps can overlap without cutting each other off.
class GameAudio {
  GameAudio._();
  static final GameAudio instance = GameAudio._();

  static const int _poolSize = 8;
  final List<AudioPlayer> _pool = [];
  int _next = 0;
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    try {
      for (var i = 0; i < _poolSize; i++) {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setPlayerMode(PlayerMode.lowLatency);
        _pool.add(p);
      }
      _ready = true;
    } catch (e) {
      debugPrint('Audio init failed: $e');
    }
  }

  Future<void> play(String asset, {double volume = 1.0}) async {
    if (!_ready || !AppState.instance.soundOn) return;
    try {
      final player = _pool[_next];
      _next = (_next + 1) % _pool.length;
      await player.stop();
      await player.setVolume(volume);
      await player.play(AssetSource(asset));
    } catch (e) {
      debugPrint('Audio play failed: $e');
    }
  }

  void dispose() {
    for (final p in _pool) {
      p.dispose();
    }
    _pool.clear();
    _ready = false;
  }
}
