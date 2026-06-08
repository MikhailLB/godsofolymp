import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/app_assets.dart';
import '../core/audio.dart';
import '../core/gods.dart';
import 'entities.dart';

enum GamePhase { ready, running, paused, over }

/// Core simulation for the falling-relics arcade. Acts as the repaint
/// [Listenable] for the canvas; ticked externally by a [Ticker].
class GameEngine extends ChangeNotifier {
  GameEngine({required this.god});

  final GodData god;
  final Random _rng = Random();

  Size size = Size.zero;
  GamePhase phase = GamePhase.ready;

  final List<Entity> entities = [];
  final List<Particle> particles = [];
  final List<FloatingText> floaters = [];
  final List<WrathBolt> bolts = [];

  // Run stats
  int score = 0;
  int coinsEarned = 0;
  int combo = 0;
  int maxCombo = 0;
  int gemsSmashed = 0;
  int lives = 3;
  int maxLives = 3;

  // Wrath
  double wrath = 0; // 0..1
  bool get wrathReady => wrath >= 1.0;
  double wrathActive = 0; // seconds remaining of active burst
  bool get isInvincible => wrathActive > 0;

  double elapsed = 0;
  double _spawnTimer = 0;
  double shake = 0;
  Offset shakeOffset = Offset.zero;

  VoidCallback? onGameOver;
  bool _gameOverFired = false;

  double get level => 1 + elapsed / 18.0;

  int get comboMultiplier {
    final step = god.perk == GodPerk.fireCombo ? 2 : 1;
    final m = 1 + (combo ~/ 8) * step;
    return m.clamp(1, 12);
  }

  void start() {
    entities.clear();
    particles.clear();
    floaters.clear();
    bolts.clear();
    score = 0;
    coinsEarned = 0;
    combo = 0;
    maxCombo = 0;
    gemsSmashed = 0;
    maxLives = god.perk == GodPerk.extraLife ? 4 : 3;
    lives = maxLives;
    wrath = 0;
    wrathActive = 0;
    elapsed = 0;
    _spawnTimer = 0.6;
    shake = 0;
    shakeOffset = Offset.zero;
    _gameOverFired = false;
    phase = GamePhase.running;
    notifyListeners();
  }

  void pause() {
    if (phase == GamePhase.running) {
      phase = GamePhase.paused;
      notifyListeners();
    }
  }

  void resume() {
    if (phase == GamePhase.paused) {
      phase = GamePhase.running;
      notifyListeners();
    }
  }

  // ---- Tuning helpers ----
  double get _fallBase => size.height * (0.30 + 0.030 * level);
  double get _spawnInterval => (0.95 - 0.055 * level).clamp(0.34, 0.95);
  double get _rockChance => (0.12 + 0.017 * level).clamp(0.12, 0.40);

  void update(double dt) {
    if (phase != GamePhase.running) return;
    if (dt > 0.05) dt = 0.05; // clamp big frame gaps
    elapsed += dt;

    // Spawn
    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      _spawn();
      _spawnTimer = _spawnInterval * (0.8 + _rng.nextDouble() * 0.5);
      // occasional double spawn at higher levels
      if (level > 4 && _rng.nextDouble() < 0.25) _spawn();
    }

    // Wrath active burst timer
    if (wrathActive > 0) {
      wrathActive -= dt;
      if (_rng.nextDouble() < dt * 16) _spawnWrathBolt();
    }

    _updateEntities(dt);
    _updateParticles(dt);
    _updateFloaters(dt);
    _updateBolts(dt);

    if (shake > 0) {
      shake = (shake - dt * 60).clamp(0, 100);
      final mag = shake;
      shakeOffset = Offset(
        (_rng.nextDouble() * 2 - 1) * mag,
        (_rng.nextDouble() * 2 - 1) * mag,
      );
    } else {
      shakeOffset = Offset.zero;
    }

    notifyListeners();
  }

  void _updateEntities(double dt) {
    for (final e in entities) {
      if (e.spawnScale < 1) {
        e.spawnScale = (e.spawnScale + dt * 6).clamp(0.0, 1.0);
      }
      e.x += e.vx * dt;
      e.y += e.vy * dt;
      e.rotation += e.angular * dt;
      // gentle gravity for natural feel
      e.vy += 40 * dt;
      // bounce off side walls a touch
      if (e.x < e.drawW * 0.4 && e.vx < 0) e.vx = -e.vx * 0.6;
      if (e.x > size.width - e.drawW * 0.4 && e.vx > 0) e.vx = -e.vx * 0.6;

      if (e.y - e.hitRadius > size.height + 20) {
        e.dead = true;
        // Letting a sacred bolt fall costs a life. Coins and rocks are
        // harmless when they slip past the bottom.
        if (e.type == EntityType.gem && !isInvincible) {
          _loseLife(rock: false, x: e.x);
        }
      }
    }
    entities.removeWhere((e) => e.dead);
  }

  void _updateParticles(double dt) {
    for (final p in particles) {
      p.life -= dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += p.gravity * dt;
      p.vx *= 0.98;
    }
    particles.removeWhere((p) => p.dead);
  }

  void _updateFloaters(double dt) {
    for (final f in floaters) {
      f.life -= dt;
      f.y -= 42 * dt;
    }
    floaters.removeWhere((f) => f.dead);
  }

  void _updateBolts(double dt) {
    for (final b in bolts) {
      b.life -= dt;
    }
    bolts.removeWhere((b) => b.dead);
  }

  // ---- Spawning ----
  void _spawn() {
    final w = size.width;
    final unit = w;
    final roll = _rng.nextDouble();
    if (roll < _rockChance) {
      _spawnRock(unit);
    } else if (roll < _rockChance + 0.16) {
      _spawnCoin(unit);
    } else {
      _spawnGem(unit);
    }
  }

  double _randX(double drawW) {
    final margin = drawW * 0.55;
    return margin + _rng.nextDouble() * (size.width - margin * 2);
  }

  void _spawnGem(double unit) {
    final kind = _pickGem();
    final h = unit * 0.205;
    final wd = h * 0.61;
    final speed = _fallBase * (0.85 + _rng.nextDouble() * 0.4);
    entities.add(Entity(
      type: EntityType.gem,
      asset: kind.asset,
      x: _randX(wd),
      y: -h,
      vx: (_rng.nextDouble() * 2 - 1) * unit * 0.10,
      vy: speed,
      drawW: wd,
      drawH: h,
      rotation: (_rng.nextDouble() * 2 - 1) * 0.4,
      angular: (_rng.nextDouble() * 2 - 1) * 1.6,
      gem: kind,
    ));
  }

  void _spawnCoin(double unit) {
    final s = unit * 0.155;
    final speed = _fallBase * (0.8 + _rng.nextDouble() * 0.35);
    entities.add(Entity(
      type: EntityType.coin,
      asset: AppImg.coin,
      x: _randX(s),
      y: -s,
      vx: (_rng.nextDouble() * 2 - 1) * unit * 0.08,
      vy: speed,
      drawW: s,
      drawH: s,
      rotation: 0,
      angular: (_rng.nextDouble() * 2 - 1) * 2.2,
      coinValue: 1 + _rng.nextInt(3),
    ));
  }

  void _spawnRock(double unit) {
    final wd = unit * (0.22 + _rng.nextDouble() * 0.06);
    final hd = wd / 1.12;
    final speed = _fallBase * (0.78 + _rng.nextDouble() * 0.3);
    entities.add(Entity(
      type: EntityType.rock,
      asset: AppImg.rocks[_rng.nextInt(AppImg.rocks.length)],
      x: _randX(wd),
      y: -hd,
      vx: (_rng.nextDouble() * 2 - 1) * unit * 0.06,
      vy: speed,
      drawW: wd,
      drawH: hd,
      rotation: (_rng.nextDouble() * 2 - 1) * 0.3,
      angular: (_rng.nextDouble() * 2 - 1) * 1.0,
    ));
  }

  GemKind _pickGem() {
    final total = GemKind.values.fold<double>(0, (s, k) => s + k.weight);
    var r = _rng.nextDouble() * total;
    for (final k in GemKind.values) {
      if (r < k.weight) return k;
      r -= k.weight;
    }
    return GemKind.blue;
  }

  // ---- Input ----
  void handleTapDown(Offset p) {
    if (phase != GamePhase.running) return;
    for (var i = entities.length - 1; i >= 0; i--) {
      final e = entities[i];
      if (e.dead) continue;
      if (e.hitTest(p)) {
        _resolveHit(e);
        return;
      }
    }
  }

  void _resolveHit(Entity e) {
    switch (e.type) {
      case EntityType.gem:
        final pts = e.gem!.points * comboMultiplier;
        score += pts;
        combo += 1;
        gemsSmashed += 1;
        if (combo > maxCombo) maxCombo = combo;
        final charge = 0.05 * (god.perk == GodPerk.stormCharge ? 1.35 : 1.0);
        if (!wrathReady) wrath = (wrath + charge).clamp(0.0, 1.0);
        _burst(e.x, e.y, e.gem!.color, 14);
        floaters.add(FloatingText(
          x: e.x,
          y: e.y,
          text: comboMultiplier > 1 ? '+$pts  x$comboMultiplier' : '+$pts',
          color: e.gem!.color,
          life: 0.9,
          size: 20 + comboMultiplier.toDouble(),
        ));
        GameAudio.instance.play(AppSfx.tap, volume: 0.7);
        HapticFeedback.selectionClick();
        e.dead = true;
        break;
      case EntityType.coin:
        final val = e.coinValue * (god.perk == GodPerk.richTide ? 2 : 1);
        coinsEarned += val;
        _burst(e.x, e.y, const Color(0xFFFFD54A), 12);
        floaters.add(FloatingText(
          x: e.x,
          y: e.y,
          text: '+$val',
          color: const Color(0xFFFFE082),
          life: 0.9,
          size: 22,
        ));
        GameAudio.instance.play(AppSfx.coin, volume: 0.7);
        HapticFeedback.selectionClick();
        e.dead = true;
        break;
      case EntityType.rock:
        e.dead = true;
        if (isInvincible) {
          _explode(e.x, e.y);
          break;
        }
        _loseLife(rock: true, x: e.x, y: e.y);
        break;
    }
    notifyListeners();
  }

  /// Single point of truth for losing a life: missed bolt or struck rock.
  void _loseLife({required bool rock, double? x, double? y}) {
    if (phase != GamePhase.running || lives <= 0) return;
    combo = 0;
    lives -= 1;
    if (rock) {
      shake = 14;
      _explode(x ?? size.width / 2, y ?? size.height / 2);
      GameAudio.instance.play(AppSfx.rock, volume: 0.8);
      HapticFeedback.heavyImpact();
    } else {
      shake = 7;
      GameAudio.instance.play(AppSfx.miss, volume: 0.7);
      HapticFeedback.mediumImpact();
      floaters.add(FloatingText(
        x: (x ?? size.width / 2).clamp(40.0, size.width - 40),
        y: size.height - 90,
        text: 'MISS!',
        color: const Color(0xFFE2495A),
        life: 0.85,
        size: 26,
      ));
    }
    if (lives <= 0) {
      lives = 0;
      _triggerGameOver();
    }
    notifyListeners();
  }

  void activateWrath() {
    if (!wrathReady || phase != GamePhase.running) return;
    wrath = 0;
    wrathActive = 1.4;
    GameAudio.instance.play(AppSfx.wrath, volume: 0.9);
    HapticFeedback.heavyImpact();
    // Sweep the board: collect relics, shatter rocks.
    for (final e in entities) {
      if (e.dead) continue;
      switch (e.type) {
        case EntityType.gem:
          final pts = e.gem!.points * comboMultiplier;
          score += pts;
          gemsSmashed += 1;
          combo += 1;
          _burst(e.x, e.y, e.gem!.color, 10);
          break;
        case EntityType.coin:
          coinsEarned += e.coinValue * (god.perk == GodPerk.richTide ? 2 : 1);
          _burst(e.x, e.y, const Color(0xFFFFD54A), 10);
          break;
        case EntityType.rock:
          _explode(e.x, e.y);
          break;
      }
      e.dead = true;
    }
    if (combo > maxCombo) maxCombo = combo;
    for (var i = 0; i < 10; i++) {
      _spawnWrathBolt();
    }
    notifyListeners();
  }

  void _spawnWrathBolt() {
    final x = _rng.nextDouble() * size.width;
    final pts = <Offset>[];
    var y = 0.0;
    var cx = x;
    while (y < size.height) {
      pts.add(Offset(cx, y));
      y += size.height / 9;
      cx = x + (_rng.nextDouble() * 2 - 1) * size.width * 0.06;
    }
    bolts.add(WrathBolt(
      x: x,
      points: pts,
      life: 0.45,
      color: god.glow,
      width: 3 + _rng.nextDouble() * 4,
    ));
  }

  void _burst(double x, double y, Color color, int count) {
    for (var i = 0; i < count; i++) {
      final a = _rng.nextDouble() * pi * 2;
      final sp = 80 + _rng.nextDouble() * 260;
      particles.add(Particle(
        x: x,
        y: y,
        vx: cos(a) * sp,
        vy: sin(a) * sp - 40,
        life: 0.4 + _rng.nextDouble() * 0.4,
        maxLife: 0.8,
        size: 3 + _rng.nextDouble() * 5,
        color: color,
        gravity: 420,
      ));
    }
  }

  void _explode(double x, double y) {
    for (var i = 0; i < 18; i++) {
      final a = _rng.nextDouble() * pi * 2;
      final sp = 60 + _rng.nextDouble() * 300;
      final gray = 110 + _rng.nextInt(90);
      particles.add(Particle(
        x: x,
        y: y,
        vx: cos(a) * sp,
        vy: sin(a) * sp - 60,
        life: 0.4 + _rng.nextDouble() * 0.5,
        maxLife: 0.9,
        size: 4 + _rng.nextDouble() * 7,
        color: Color.fromARGB(255, gray, gray, gray),
        gravity: 700,
      ));
    }
    // flash sparks
    _burst(x, y, const Color(0xFFFFB74D), 8);
  }

  void _triggerGameOver() {
    if (_gameOverFired) return;
    _gameOverFired = true;
    phase = GamePhase.over;
    GameAudio.instance.play(AppSfx.gameOver, volume: 0.9);
    onGameOver?.call();
    notifyListeners();
  }
}
