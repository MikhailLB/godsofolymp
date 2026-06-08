import 'dart:ui';

import '../core/app_assets.dart';

enum GemKind { blue, green, red, gold }

extension GemKindData on GemKind {
  int get points {
    switch (this) {
      case GemKind.blue:
        return 5;
      case GemKind.green:
        return 10;
      case GemKind.red:
        return 25;
      case GemKind.gold:
        return 50;
    }
  }

  /// Spawn weight (higher = more common).
  double get weight {
    switch (this) {
      case GemKind.blue:
        return 46;
      case GemKind.green:
        return 28;
      case GemKind.red:
        return 17;
      case GemKind.gold:
        return 9;
    }
  }

  String get asset {
    switch (this) {
      case GemKind.blue:
        return AppImg.gemBlue;
      case GemKind.green:
        return AppImg.gemGreen;
      case GemKind.red:
        return AppImg.gemRed;
      case GemKind.gold:
        return AppImg.gemGold;
    }
  }

  Color get color {
    switch (this) {
      case GemKind.blue:
        return const Color(0xFF36C8FF);
      case GemKind.green:
        return const Color(0xFF49E06B);
      case GemKind.red:
        return const Color(0xFFFF4D5E);
      case GemKind.gold:
        return const Color(0xFFFFD54A);
    }
  }
}

enum EntityType { gem, coin, rock }

class Entity {
  Entity({
    required this.type,
    required this.asset,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.drawW,
    required this.drawH,
    required this.rotation,
    required this.angular,
    this.gem,
    this.coinValue = 1,
  });

  final EntityType type;
  final String asset;
  double x;
  double y;
  double vx;
  double vy;
  double drawW;
  double drawH;
  double rotation;
  double angular;
  final GemKind? gem;
  final int coinValue;

  bool dead = false;
  double spawnScale = 0.0; // pop-in animation 0..1

  double get hitRadius => (drawW > drawH ? drawW : drawH) * 0.46;

  bool hitTest(Offset p) {
    final dx = p.dx - x;
    final dy = p.dy - y;
    return dx * dx + dy * dy <= hitRadius * hitRadius;
  }
}

class Particle {
  Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.maxLife,
    required this.size,
    required this.color,
    this.gravity = 600,
    this.shrink = true,
  });

  double x;
  double y;
  double vx;
  double vy;
  double life;
  final double maxLife;
  double size;
  final Color color;
  final double gravity;
  final bool shrink;

  bool get dead => life <= 0;
  double get t => (life / maxLife).clamp(0.0, 1.0);
}

class FloatingText {
  FloatingText({
    required this.x,
    required this.y,
    required this.text,
    required this.color,
    required this.life,
    this.size = 22,
  });

  double x;
  double y;
  final String text;
  final Color color;
  double life;
  final double maxLife = 0.9;
  final double size;

  bool get dead => life <= 0;
}

/// A decorative wrath lightning bolt streaking down the screen.
class WrathBolt {
  WrathBolt({
    required this.x,
    required this.points,
    required this.life,
    required this.color,
    required this.width,
  });

  final double x;
  final List<Offset> points;
  double life;
  final double maxLife = 0.45;
  final Color color;
  final double width;

  bool get dead => life <= 0;
}
