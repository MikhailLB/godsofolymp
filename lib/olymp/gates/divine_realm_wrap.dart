import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_assets.dart';
import '../../core/app_state.dart';
import '../../core/audio.dart';
import '../../core/gods.dart';
import '../../core/image_store.dart';
import '../../core/theme.dart';
import '../../screens/main_menu.dart';

/// Wraps the existing white-realm (game) entry. Performs the
/// asset/audio preloading that the original splash used to do
/// and forces portrait orientation while the game is on screen.
class DivineRealmWrap extends StatefulWidget {
  const DivineRealmWrap({super.key});

  @override
  State<DivineRealmWrap> createState() => _DivineRealmWrapState();
}

class _DivineRealmWrapState extends State<DivineRealmWrap>
    with SingleTickerProviderStateMixin {
  bool _ready = false;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _warmGame();
  }

  Future<void> _warmGame() async {
    await AppState.instance.load();
    await GameAudio.instance.init();

    final paths = <String>{
      AppImg.coin,
      AppImg.gemBlue,
      AppImg.gemGreen,
      AppImg.gemRed,
      AppImg.gemGold,
      ...AppImg.rocks,
      for (final g in Gods.all) ...[g.background, g.sprite],
    };
    await ImageStore.instance.loadAll(paths);

    if (!mounted) return;
    setState(() => _ready = true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return const MainMenu();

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
                  child: Text('SUMMONING GODS...', style: AppText.heading(20)),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: 180,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: const LinearProgressIndicator(
                      minHeight: 6,
                      backgroundColor: Colors.black38,
                      valueColor: AlwaysStoppedAnimation(AppColors.gold),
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
