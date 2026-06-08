import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../core/app_state.dart';
import '../core/audio.dart';
import '../core/links.dart';
import '../core/theme.dart';
import '../widgets/olymp_background.dart';
import 'webview_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    return Scaffold(
      body: OlympBackground(
        image: AppImg.poseidonBg,
        darken: 0.6,
        child: SafeArea(
          child: AnimatedBuilder(
            animation: state,
            builder: (context, _) {
              return Column(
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
                          child: Text('SETTINGS',
                              textAlign: TextAlign.center,
                              style: AppText.title(24)),
                        ),
                        const SizedBox(width: 46),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      children: [
                        _ToggleTile(
                          icon: Icons.volume_up,
                          label: 'Sound Effects',
                          value: state.soundOn,
                          onChanged: (v) {
                            state.setSound(v);
                            if (v) {
                              GameAudio.instance
                                  .play(AppSfx.button, volume: 0.6);
                            }
                          },
                        ),
                        const SizedBox(height: 20),
                        _statsPanel(state),
                        const SizedBox(height: 20),
                        _linkTile(
                          context,
                          icon: Icons.privacy_tip,
                          label: 'Privacy Policy',
                          title: 'Privacy Policy',
                          url: AppLinks.privacy,
                        ),
                        const SizedBox(height: 12),
                        _linkTile(
                          context,
                          icon: Icons.support_agent,
                          label: 'Support',
                          title: 'Support',
                          url: AppLinks.support,
                        ),
                        const SizedBox(height: 24),
                        GoldButton(
                          label: 'RESET PROGRESS',
                          icon: Icons.delete_forever,
                          color: AppColors.danger,
                          height: 54,
                          onTap: () => _confirmReset(context, state),
                        ),
                        const SizedBox(height: 20),
                        Center(
                          child: Text('Gods of Olymp  v1.0.0',
                              style: AppText.body(13, color: Colors.white54)),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _statsPanel(AppState state) {
    return OlympPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text('YOUR LEGEND', style: AppText.heading(18)),
          const SizedBox(height: 12),
          _stat('High Score', '${state.highScore}'),
          _stat('Best Combo', 'x${state.bestCombo}'),
          _stat('Trials Played', '${state.gamesPlayed}'),
          _stat('Gems Smashed', '${state.totalGemsSmashed}'),
          _stat('Coins', '${state.coins}'),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppText.body(15)),
          Text(value, style: AppText.number(18)),
        ],
      ),
    );
  }

  Widget _linkTile(BuildContext context,
      {required IconData icon,
      required String label,
      required String title,
      required String url}) {
    return GestureDetector(
      onTap: () {
        GameAudio.instance.play(AppSfx.button, volume: 0.6);
        Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => WebViewScreen(title: title, url: url),
        ));
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.gold, size: 24),
            const SizedBox(width: 14),
            Text(label, style: AppText.heading(16)),
            const Spacer(),
            const Icon(Icons.open_in_new, color: Colors.white54, size: 20),
          ],
        ),
      ),
    );
  }

  void _confirmReset(BuildContext context, AppState state) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.midNavy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.gold.withValues(alpha: 0.6)),
        ),
        title: Text('Reset Progress?', style: AppText.heading(20)),
        content: Text(
          'This will erase your coins, records and unlocked gods. This cannot be undone.',
          style: AppText.body(15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('CANCEL',
                style: AppText.heading(15, color: Colors.white70)),
          ),
          TextButton(
            onPressed: () {
              state.resetProgress();
              Navigator.of(ctx).pop();
            },
            child: Text('RESET',
                style: AppText.heading(15, color: AppColors.danger)),
          ),
        ],
      ),
    );
  }
}

class _ToggleTile extends StatelessWidget {
  const _ToggleTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.gold, size: 24),
          const SizedBox(width: 14),
          Text(label, style: AppText.heading(16)),
          const Spacer(),
          Switch(
            value: value,
            activeThumbColor: AppColors.gold,
            activeTrackColor: AppColors.goldDeep,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
