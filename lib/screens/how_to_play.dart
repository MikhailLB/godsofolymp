import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../core/theme.dart';
import '../widgets/olymp_background.dart';

class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OlympBackground(
        image: AppImg.zeusBg,
        darken: 0.6,
        child: SafeArea(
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
                      child: Text('HOW TO PLAY',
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
                  children: const [
                    _Rule(
                      image: AppImg.gemBlue,
                      title: 'Smite the Bolts',
                      text:
                          'Tap falling lightning gems to shatter them for points. '
                          'Rarer colors are worth far more — gold bolts are a jackpot. '
                          'Never let a bolt fall past the bottom: every missed bolt costs a life!',
                    ),
                    _Rule(
                      image: AppImg.coin,
                      title: 'Gather Coins',
                      text:
                          'Tap golden coins to bank them. Spend coins in the '
                          'Pantheon to unlock new gods.',
                    ),
                    _Rule(
                      image: AppImg.rock,
                      title: 'Beware the Rocks!',
                      text:
                          'Never tap the falling boulders — each one you strike '
                          'costs a life. Let them fall harmlessly past instead. '
                          'Lose all your lives and the trial ends.',
                    ),
                    _Rule(
                      icon: Icons.local_fire_department,
                      title: 'Build Combos',
                      text:
                          'Smashing gems without missing builds a combo '
                          'multiplier. Missing a gem or hitting a rock resets it.',
                    ),
                    _Rule(
                      icon: Icons.bolt,
                      title: 'Unleash Wrath',
                      text:
                          'Collecting gems charges your Wrath meter. When full, '
                          'tap the glowing orb to clear the board, shatter every '
                          'rock and sweep up all relics at once.',
                    ),
                    _Rule(
                      icon: Icons.account_balance,
                      title: 'Choose your God',
                      text:
                          'Each god grants a unique divine blessing. Pick the '
                          'one that fits your style in the Pantheon.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule({this.image, this.icon, required this.title, required this.text});
  final String? image;
  final IconData? icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 54,
            height: 54,
            child: image != null
                ? Image.asset(image!, fit: BoxFit.contain)
                : Icon(icon, color: AppColors.gold, size: 44),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.heading(18)),
                const SizedBox(height: 4),
                Text(text, style: AppText.body(14.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
