import 'package:flutter/material.dart';

import 'app_assets.dart';

enum GodPerk {
  /// Zeus: wrath meter charges faster.
  stormCharge,

  /// Poseidon: coins are worth double.
  richTide,

  /// Hades: start each run with an extra life.
  extraLife,

  /// Prometheus: combo multiplier scales harder.
  fireCombo,
}

class GodData {
  const GodData({
    required this.id,
    required this.name,
    required this.title,
    required this.sprite,
    required this.background,
    required this.accent,
    required this.glow,
    required this.cost,
    required this.perk,
    required this.perkName,
    required this.perkDesc,
    required this.lore,
  });

  final String id;
  final String name;
  final String title;
  final String sprite;
  final String background;
  final Color accent;
  final Color glow;
  final int cost;
  final GodPerk perk;
  final String perkName;
  final String perkDesc;
  final String lore;

  bool get isFree => cost == 0;
}

class Gods {
  Gods._();

  static const List<GodData> all = [
    GodData(
      id: 'zeus',
      name: 'ZEUS',
      title: 'King of the Sky',
      sprite: AppImg.zeus,
      background: AppImg.zeusBg,
      accent: Color(0xFF4FC3F7),
      glow: Color(0xFFB3E5FC),
      cost: 0,
      perk: GodPerk.stormCharge,
      perkName: 'Master of Storms',
      perkDesc: 'Wrath meter charges 35% faster.',
      lore: 'Ruler of Olympus, wielder of the thunderbolt. His storm bends to no mortal.',
    ),
    GodData(
      id: 'poseidon',
      name: 'POSEIDON',
      title: 'Lord of the Seas',
      sprite: AppImg.poseidon,
      background: AppImg.poseidonBg,
      accent: Color(0xFF26C6DA),
      glow: Color(0xFFA7FFEB),
      cost: 600,
      perk: GodPerk.richTide,
      perkName: 'Tide of Riches',
      perkDesc: 'Every coin is worth double.',
      lore: 'Earth-shaker of the deep. The tides carry treasures to those he favors.',
    ),
    GodData(
      id: 'hades',
      name: 'HADES',
      title: 'King of the Underworld',
      sprite: AppImg.hades,
      background: AppImg.hadesBg,
      accent: Color(0xFFB388FF),
      glow: Color(0xFFE1BEE7),
      cost: 1800,
      perk: GodPerk.extraLife,
      perkName: 'Lord of Souls',
      perkDesc: 'Begin each trial with an extra life.',
      lore: 'Sovereign of the dead. He grants a second breath to his champions.',
    ),
    GodData(
      id: 'prometheus',
      name: 'PROMETHEUS',
      title: 'Bringer of Fire',
      sprite: AppImg.prometheus,
      background: AppImg.prometheusBg,
      accent: Color(0xFFFF7043),
      glow: Color(0xFFFFCCBC),
      cost: 3600,
      perk: GodPerk.fireCombo,
      perkName: 'Stolen Fire',
      perkDesc: 'Combo bonus burns twice as bright.',
      lore: 'Titan who gifted fire to mankind. His flame fuels relentless combos.',
    ),
  ];

  static GodData byId(String id) =>
      all.firstWhere((g) => g.id == id, orElse: () => all.first);
}
