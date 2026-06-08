import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../core/app_state.dart';
import '../core/audio.dart';
import '../core/links.dart';
import '../core/theme.dart';
import '../widgets/coin_badge.dart';
import '../widgets/olymp_background.dart';
import 'game_screen.dart';
import 'how_to_play.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';
import 'webview_screen.dart';

class MainMenu extends StatefulWidget {
  const MainMenu({super.key});

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> with SingleTickerProviderStateMixin {
  late final AnimationController _float;

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  void _click() => GameAudio.instance.play(AppSfx.button, volume: 0.6);

  Future<void> _go(Widget page) async {
    _click();
    await Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, anim, _, child) => FadeTransition(
          opacity: anim,
          child: child,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    return Scaffold(
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          final god = state.selectedGod;
          return OlympBackground(
            image: god.background,
            darken: 0.5,
            alignment: Alignment.topCenter,
            child: SafeArea(
              child: Column(
                children: [
                  // Top bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.emoji_events,
                                color: AppColors.gold, size: 20),
                            const SizedBox(width: 6),
                            Text('BEST  ${state.highScore}',
                                style: AppText.heading(15)),
                          ],
                        ),
                        CoinBadge(coins: state.coins),
                      ],
                    ),
                  ),

                  // Logo
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Image.asset(AppImg.gameName,
                        width: MediaQuery.of(context).size.width * 0.82),
                  ),

                  // Selected god portrait, gently floating
                  Expanded(
                    child: AnimatedBuilder(
                      animation: _float,
                      builder: (context, child) {
                        final dy = (_float.value - 0.5) * 16;
                        return Transform.translate(
                          offset: Offset(0, dy),
                          child: child,
                        );
                      },
                      child: ShaderMask(
                        shaderCallback: (rect) => LinearGradient(
                          begin: Alignment.center,
                          end: Alignment.bottomCenter,
                          colors: [Colors.white, Colors.white.withValues(alpha: 0)],
                          stops: const [0.78, 1],
                        ).createShader(rect),
                        blendMode: BlendMode.dstIn,
                        child: Image.asset(god.sprite, fit: BoxFit.contain),
                      ),
                    ),
                  ),

                  // God name chip
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.panel,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: god.accent.withValues(alpha: 0.8), width: 1.5),
                    ),
                    child: Text(god.name, style: AppText.heading(18, color: god.glow)),
                  ),

                  // Buttons
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 36),
                    child: Column(
                      children: [
                        GoldButton(
                          label: 'PLAY',
                          icon: Icons.bolt,
                          width: double.infinity,
                          height: 66,
                          fontSize: 26,
                          onTap: () => _go(const GameScreen()),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: GoldButton(
                                label: 'GODS',
                                icon: Icons.account_balance,
                                fontSize: 17,
                                color: AppColors.skyBlue,
                                onTap: () => _go(const ShopScreen()),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GoldButton(
                                label: 'HOW TO',
                                icon: Icons.help_outline,
                                fontSize: 17,
                                color: AppColors.skyBlue,
                                onTap: () => _go(const HowToPlayScreen()),
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 60,
                              child: GoldButton(
                                label: '',
                                icon: Icons.settings,
                                fontSize: 20,
                                color: AppColors.skyBlue,
                                onTap: () => _go(const SettingsScreen()),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Footer legal links
                  Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _LinkText(
                          label: 'Privacy Policy',
                          onTap: () => _go(const WebViewScreen(
                            title: 'Privacy Policy',
                            url: AppLinks.privacy,
                          )),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text('•', style: AppText.body(14)),
                        ),
                        _LinkText(
                          label: 'Support',
                          onTap: () => _go(const WebViewScreen(
                            title: 'Support',
                            url: AppLinks.support,
                          )),
                        ),
                      ],
                    ),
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

class _LinkText extends StatelessWidget {
  const _LinkText({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: AppText.body(14, color: AppColors.goldLight).copyWith(
          decoration: TextDecoration.underline,
          decorationColor: AppColors.goldLight,
        ),
      ),
    );
  }
}
