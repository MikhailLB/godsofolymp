import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../core/app_state.dart';
import '../core/audio.dart';
import '../core/gods.dart';
import '../core/image_store.dart';
import '../core/theme.dart';
import 'main_menu.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _boot();
  }

  Future<void> _boot() async {
    final started = DateTime.now();
    await AppState.instance.load();
    await GameAudio.instance.init();

    // Decode all sprites + every god backdrop & portrait for smooth menus.
    final assets = <String>{
      AppImg.coin,
      AppImg.gemBlue,
      AppImg.gemGreen,
      AppImg.gemRed,
      AppImg.gemGold,
      ...AppImg.rocks,
      for (final g in Gods.all) ...[g.background, g.sprite],
    };
    await ImageStore.instance.loadAll(assets);

    // Keep the splash visible for a beat.
    final elapsed = DateTime.now().difference(started);
    final remaining = const Duration(milliseconds: 1600) - elapsed;
    if (remaining > Duration.zero) await Future.delayed(remaining);

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => const MainMenu(),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(AppImg.loadingV, fit: BoxFit.cover),
          Align(
            alignment: const Alignment(0, 0.86),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FadeTransition(
                  opacity: _pulse.drive(Tween(begin: 0.35, end: 1.0)),
                  child: Text('LOADING...', style: AppText.heading(20)),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: 180,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: const LinearProgressIndicator(
                      minHeight: 6,
                      backgroundColor: Colors.black38,
                      valueColor:
                          AlwaysStoppedAnimation(AppColors.gold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
