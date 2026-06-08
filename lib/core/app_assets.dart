/// Centralized asset paths for Gods of Olymp.
class AppImg {
  AppImg._();

  static const String _base = 'assets/images/';

  static const String gameName = '${_base}Game_Name_t.png';
  static const String logo = '${_base}Logo_1.webp';
  static const String coin = '${_base}Coin_asset.webp';

  static const String rock = '${_base}Rock_01_asset.webp';
  static const List<String> rocks = [
    '${_base}Rock_01_asset.webp',
    '${_base}Rock_02_asset.webp',
  ];

  /// Gem lightning bolts, indexed by [GemKind].
  static const String gemBlue = '${_base}Lightning_02_asset.webp';
  static const String gemGreen = '${_base}Lighting_04_asset.webp';
  static const String gemRed = '${_base}Lightning_01_asset.webp';
  static const String gemGold = '${_base}Lightning_03_asset.webp';

  // Gods
  static const String zeus = '${_base}Zeus_asset.webp';
  static const String zeusBg = '${_base}Zeus_bg_asset.webp';
  static const String poseidon = '${_base}Poseidon_asset.webp';
  static const String poseidonBg = '${_base}Poseison_bg_asset.webp';
  static const String hades = '${_base}Aid_asset.webp';
  static const String hadesBg = '${_base}Aid_bg_asset.webp';
  static const String prometheus = '${_base}Prometei_asset.webp';
  static const String prometheusBg = '${_base}Prometei_bg_asset.webp';

  // Loading splash (Notification & NoWifi screens are intentionally unused).
  static const String loadingV = '${_base}Vertical_Loading_Screen.webp';

  /// All in-game sprite paths that must be decoded into ui.Image before play.
  static List<String> gameSprites(String godBg) => [
        coin,
        gemBlue,
        gemGreen,
        gemRed,
        gemGold,
        ...rocks,
        godBg,
      ];
}

class AppSfx {
  AppSfx._();
  static const String tap = 'sfx/tap.wav';
  static const String coin = 'sfx/coin.wav';
  static const String rock = 'sfx/rock.wav';
  static const String wrath = 'sfx/wrath.wav';
  static const String button = 'sfx/button.wav';
  static const String unlock = 'sfx/unlock.wav';
  static const String gameOver = 'sfx/gameover.wav';
  static const String miss = 'sfx/miss.wav';
}
