import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../core/app_state.dart';
import '../core/audio.dart';
import '../core/gods.dart';
import '../core/theme.dart';
import '../widgets/coin_badge.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  late final PageController _controller;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    final initial =
        Gods.all.indexWhere((g) => g.id == AppState.instance.selectedGodId);
    _page = initial < 0 ? 0 : initial;
    _controller = PageController(initialPage: _page, viewportFraction: 0.88);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: AppText.body(15)),
        backgroundColor: AppColors.midNavy,
        duration: const Duration(milliseconds: 1400),
      ),
    );
  }

  void _onPrimary(GodData god) {
    final state = AppState.instance;
    if (state.isUnlocked(god.id)) {
      if (state.selectedGodId != god.id) {
        state.selectGod(god.id);
        GameAudio.instance.play(AppSfx.button, volume: 0.6);
      }
    } else {
      if (state.canAfford(god.cost)) {
        state.buyGod(god);
        state.selectGod(god.id);
        GameAudio.instance.play(AppSfx.unlock, volume: 0.8);
        _showSnack('${god.name} joins your pantheon!');
      } else {
        GameAudio.instance.play(AppSfx.miss, volume: 0.5);
        _showSnack('Not enough coins. Need ${god.cost - state.coins} more.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    return Scaffold(
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          final god = Gods.all[_page];
          return Stack(
            fit: StackFit.expand,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: Image.asset(
                  god.background,
                  key: ValueKey(god.id),
                  fit: BoxFit.cover,
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.55),
                      Colors.black.withValues(alpha: 0.25),
                      Colors.black.withValues(alpha: 0.85),
                    ],
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                      child: Row(
                        children: [
                          CircleIconButton(
                            icon: Icons.arrow_back,
                            onTap: () => Navigator.of(context).pop(),
                          ),
                          Expanded(
                            child: Text('PANTHEON',
                                textAlign: TextAlign.center,
                                style: AppText.title(24)),
                          ),
                          CoinBadge(coins: state.coins, fontSize: 15),
                        ],
                      ),
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: Gods.all.length,
                        onPageChanged: (i) => setState(() => _page = i),
                        itemBuilder: (context, i) => _GodCard(
                          god: Gods.all[i],
                          active: i == _page,
                        ),
                      ),
                    ),
                    _buildPrimaryButton(god, state),
                    const SizedBox(height: 10),
                    _buildDots(),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPrimaryButton(GodData god, AppState state) {
    final unlocked = state.isUnlocked(god.id);
    final selected = state.selectedGodId == god.id;
    String label;
    IconData icon;
    Color color;
    if (selected) {
      label = 'SELECTED';
      icon = Icons.check_circle;
      color = Colors.green.shade400;
    } else if (unlocked) {
      label = 'SELECT';
      icon = Icons.touch_app;
      color = AppColors.gold;
    } else {
      label = 'UNLOCK  ${god.cost}';
      icon = Icons.lock_open;
      color = state.canAfford(god.cost) ? AppColors.gold : Colors.grey;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: GoldButton(
        label: label,
        icon: icon,
        width: double.infinity,
        height: 62,
        fontSize: 20,
        color: color,
        enabled: !selected,
        onTap: () => _onPrimary(god),
      ),
    );
  }

  Widget _buildDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(Gods.all.length, (i) {
        final active = i == _page;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: active ? 22 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: active ? AppColors.gold : Colors.white38,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}

class _GodCard extends StatelessWidget {
  const _GodCard({required this.god, required this.active});
  final GodData god;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final unlocked = AppState.instance.isUnlocked(god.id);
    return AnimatedScale(
      scale: active ? 1.0 : 0.9,
      duration: const Duration(milliseconds: 250),
      child: Column(
        children: [
          Expanded(
            child: ShaderMask(
              shaderCallback: (rect) => LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: [Colors.white, Colors.white.withValues(alpha: 0)],
                stops: const [0.82, 1],
              ).createShader(rect),
              blendMode: BlendMode.dstIn,
              child: unlocked
                  ? Image.asset(god.sprite, fit: BoxFit.contain)
                  : ColorFiltered(
                      colorFilter: const ColorFilter.matrix(<double>[
                        0.2126, 0.7152, 0.0722, 0, 0, //
                        0.2126, 0.7152, 0.0722, 0, 0, //
                        0.2126, 0.7152, 0.0722, 0, 0, //
                        0, 0, 0, 1, 0, //
                      ]),
                      child: Image.asset(god.sprite, fit: BoxFit.contain),
                    ),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8),
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
            decoration: BoxDecoration(
              color: AppColors.panel,
              borderRadius: BorderRadius.circular(20),
              border:
                  Border.all(color: god.accent.withValues(alpha: 0.8), width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(god.name, style: AppText.title(26, color: god.glow)),
                Text(god.title, style: AppText.body(14, color: Colors.white70)),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: god.accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: god.accent.withValues(alpha: 0.5)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome,
                              color: god.glow, size: 16),
                          const SizedBox(width: 6),
                          Text(god.perkName,
                              style: AppText.heading(14, color: god.glow)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(god.perkDesc,
                          textAlign: TextAlign.center,
                          style: AppText.body(13, color: Colors.white)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(god.lore,
                    textAlign: TextAlign.center,
                    style: AppText.body(12.5, color: Colors.white60)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
