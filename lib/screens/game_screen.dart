import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/app_assets.dart';
import '../core/app_state.dart';
import '../core/audio.dart';
import '../core/theme.dart';
import '../game/game_engine.dart';
import '../game/game_painter.dart';
import '../widgets/coin_badge.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with TickerProviderStateMixin {
  late final GameEngine _engine;
  late final Ticker _ticker;
  Duration? _last;

  int _countdown = 3;
  bool _counting = true;
  bool _gameOver = false;

  @override
  void initState() {
    super.initState();
    _engine = GameEngine(god: AppState.instance.selectedGod)
      ..onGameOver = _handleGameOver;
    _ticker = createTicker(_onTick)..start();
    _startCountdown();
  }

  Future<void> _startCountdown() async {
    setState(() {
      _counting = true;
      _countdown = 3;
    });
    for (var i = 3; i >= 1; i--) {
      setState(() => _countdown = i);
      GameAudio.instance.play(AppSfx.button, volume: 0.5);
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
    }
    setState(() => _counting = false);
    _engine.start();
  }

  void _onTick(Duration elapsed) {
    final dt =
        _last == null ? 0.0 : (elapsed - _last!).inMicroseconds / 1000000.0;
    _last = elapsed;
    if (!_counting) _engine.update(dt);
  }

  void _handleGameOver() {
    AppState.instance.recordRun(
      score: _engine.score,
      coinsEarned: _engine.coinsEarned,
      gemsSmashed: _engine.gemsSmashed,
      combo: _engine.maxCombo,
    );
    setState(() => _gameOver = true);
  }

  void _restart() {
    setState(() {
      _gameOver = false;
    });
    _last = null;
    _startCountdown();
  }

  void _exitToMenu() {
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final god = _engine.god;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_engine.phase == GamePhase.running) {
          _engine.pause();
        } else if (_gameOver || _engine.phase == GamePhase.paused) {
          _exitToMenu();
        }
      },
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Background
            Image.asset(god.background, fit: BoxFit.cover),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.35),
                    Colors.black.withValues(alpha: 0.15),
                    Colors.black.withValues(alpha: 0.45),
                  ],
                ),
              ),
            ),

            // Game canvas
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _engine.handleTapDown(d.localPosition),
                child: CustomPaint(painter: GamePainter(_engine)),
              ),
            ),

            // HUD
            SafeArea(child: _buildHud()),

            // Countdown
            if (_counting) _buildCountdown(),

            // Pause overlay
            AnimatedBuilder(
              animation: _engine,
              builder: (context, _) {
                if (_engine.phase == GamePhase.paused) return _buildPause();
                return const SizedBox.shrink();
              },
            ),

            // Game over overlay
            if (_gameOver) _buildGameOver(),
          ],
        ),
      ),
    );
  }

  Widget _buildHud() {
    return AnimatedBuilder(
      animation: _engine,
      builder: (context, _) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Lives
                  Row(
                    children: List.generate(_engine.maxLives, (i) {
                      final filled = i < _engine.lives;
                      return Padding(
                        padding: const EdgeInsets.only(right: 3),
                        child: Icon(
                          filled ? Icons.favorite : Icons.favorite_border,
                          color: filled ? AppColors.heart : Colors.white24,
                          size: 26,
                        ),
                      );
                    }),
                  ),
                  const Spacer(),
                  // Score
                  Column(
                    children: [
                      Text('${_engine.score}', style: AppText.number(34)),
                      if (_engine.combo >= 2)
                        Text(
                          'COMBO x${_engine.comboMultiplier}',
                          style: AppText.heading(13,
                              color: _engine.god.glow),
                        ),
                    ],
                  ),
                  const Spacer(),
                  // Pause + coins
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      CircleIconButton(
                        icon: Icons.pause,
                        size: 40,
                        onTap: () {
                          GameAudio.instance.play(AppSfx.button, volume: 0.5);
                          _engine.pause();
                        },
                      ),
                      const SizedBox(height: 6),
                      CoinBadge(coins: _engine.coinsEarned, fontSize: 14),
                    ],
                  ),
                ],
              ),
            ),
            const Spacer(),
            // Wrath button
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: _WrathButton(engine: _engine),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCountdown() {
    return Container(
      color: Colors.black38,
      alignment: Alignment.center,
      child: TweenAnimationBuilder<double>(
        key: ValueKey(_countdown),
        tween: Tween(begin: 0.4, end: 1.2),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: Text(
          _countdown > 0 ? '$_countdown' : 'GO!',
          style: AppText.title(110, color: _engine.god.glow),
        ),
      ),
    );
  }

  Widget _buildPause() {
    return Container(
      color: Colors.black.withValues(alpha: 0.7),
      alignment: Alignment.center,
      child: OlympPanel(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('PAUSED', style: AppText.title(34)),
            const SizedBox(height: 24),
            GoldButton(
              label: 'RESUME',
              icon: Icons.play_arrow,
              width: 220,
              onTap: () {
                GameAudio.instance.play(AppSfx.button, volume: 0.5);
                _engine.resume();
              },
            ),
            const SizedBox(height: 12),
            GoldButton(
              label: 'RESTART',
              icon: Icons.refresh,
              width: 220,
              color: AppColors.skyBlue,
              onTap: () {
                GameAudio.instance.play(AppSfx.button, volume: 0.5);
                _restart();
              },
            ),
            const SizedBox(height: 12),
            GoldButton(
              label: 'MENU',
              icon: Icons.home,
              width: 220,
              color: AppColors.skyBlue,
              onTap: _exitToMenu,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameOver() {
    final isRecord = _engine.score >= AppState.instance.highScore &&
        _engine.score > 0;
    return Container(
      color: Colors.black.withValues(alpha: 0.78),
      alignment: Alignment.center,
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: OlympPanel(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('THE TRIAL ENDS', style: AppText.title(28)),
                const SizedBox(height: 6),
                if (isRecord)
                  Text('NEW RECORD!',
                      style: AppText.heading(18, color: AppColors.skyBlue)),
                const SizedBox(height: 18),
                _statRow('Score', '${_engine.score}'),
                _statRow('Best', '${AppState.instance.highScore}'),
                _statRow('Best Combo', 'x${_engine.maxCombo}'),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Earned ', style: AppText.body(18)),
                    CoinBadge(coins: _engine.coinsEarned, fontSize: 16),
                  ],
                ),
                const SizedBox(height: 22),
                GoldButton(
                  label: 'PLAY AGAIN',
                  icon: Icons.replay,
                  width: 240,
                  onTap: () {
                    GameAudio.instance.play(AppSfx.button, volume: 0.5);
                    _restart();
                  },
                ),
                const SizedBox(height: 12),
                GoldButton(
                  label: 'MENU',
                  icon: Icons.home,
                  width: 240,
                  color: AppColors.skyBlue,
                  onTap: _exitToMenu,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppText.body(18)),
          Text(value, style: AppText.number(22)),
        ],
      ),
    );
  }
}

/// Bottom-center charge button that unleashes the god's wrath when full.
class _WrathButton extends StatefulWidget {
  const _WrathButton({required this.engine});
  final GameEngine engine;

  @override
  State<_WrathButton> createState() => _WrathButtonState();
}

class _WrathButtonState extends State<_WrathButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.engine;
    final ready = e.wrathReady;
    final god = e.god;
    return GestureDetector(
      onTap: ready ? e.activateWrath : null,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, _) {
          final glow = ready ? (0.4 + _pulse.value * 0.6) : 0.0;
          final scale = ready ? (1.0 + _pulse.value * 0.06) : 1.0;
          return Transform.scale(
            scale: scale,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.panel,
                border: Border.all(
                  color: ready ? god.glow : Colors.white24,
                  width: 3,
                ),
                boxShadow: [
                  if (ready)
                    BoxShadow(
                      color: god.glow.withValues(alpha: glow),
                      blurRadius: 28,
                      spreadRadius: 4,
                    ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 86,
                    height: 86,
                    child: CircularProgressIndicator(
                      value: e.wrath,
                      strokeWidth: 7,
                      backgroundColor: Colors.white12,
                      valueColor: AlwaysStoppedAnimation(
                          ready ? god.glow : god.accent),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bolt,
                          color: ready ? god.glow : Colors.white54, size: 34),
                      Text(
                        ready ? 'WRATH' : '${(e.wrath * 100).round()}%',
                        style: AppText.heading(11,
                            color: ready ? god.glow : Colors.white54),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
