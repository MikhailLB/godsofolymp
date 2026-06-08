import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../core/theme.dart';

/// Small pill showing the player's coin balance.
class CoinBadge extends StatelessWidget {
  const CoinBadge({super.key, required this.coins, this.fontSize = 18});

  final int coins;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.7), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(AppImg.coin, width: fontSize + 8, height: fontSize + 8),
          const SizedBox(width: 6),
          Text('$coins', style: AppText.number(fontSize)),
        ],
      ),
    );
  }
}
