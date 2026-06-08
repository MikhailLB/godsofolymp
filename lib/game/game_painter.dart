import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/image_store.dart';
import 'entities.dart';
import 'game_engine.dart';

class GamePainter extends CustomPainter {
  GamePainter(this.engine) : super(repaint: engine);

  final GameEngine engine;

  @override
  void paint(Canvas canvas, Size size) {
    engine.size = size;
    final store = ImageStore.instance;

    canvas.save();
    canvas.translate(engine.shakeOffset.dx, engine.shakeOffset.dy);

    // Particles behind sprites for energy.
    final pPaint = Paint();
    for (final p in engine.particles) {
      final a = (p.t).clamp(0.0, 1.0);
      pPaint
        ..color = p.color.withValues(alpha: a)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
      canvas.drawCircle(Offset(p.x, p.y), p.size * (p.shrink ? a : 1.0), pPaint);
    }

    // Entities.
    for (final e in engine.entities) {
      final img = store.get(e.asset);
      if (img == null) continue;
      final s = _easeOut(e.spawnScale);
      final dw = e.drawW * s;
      final dh = e.drawH * s;

      // Glow halo for gems and coins.
      if (e.type != EntityType.rock) {
        final glowColor =
            e.type == EntityType.gem ? e.gem!.color : const Color(0xFFFFD54A);
        canvas.drawCircle(
          Offset(e.x, e.y),
          e.hitRadius * 0.95,
          Paint()
            ..color = glowColor.withValues(alpha: 0.30)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
        );
      }

      canvas.save();
      canvas.translate(e.x, e.y);
      canvas.rotate(e.rotation);
      final src =
          Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
      final dst = Rect.fromCenter(center: Offset.zero, width: dw, height: dh);
      canvas.drawImageRect(img, src, dst, Paint()..filterQuality = FilterQuality.medium);
      canvas.restore();
    }

    // Wrath lightning bolts.
    for (final b in engine.bolts) {
      final a = (b.life / b.maxLife).clamp(0.0, 1.0);
      final path = Path()..moveTo(b.points.first.dx, b.points.first.dy);
      for (final pt in b.points.skip(1)) {
        path.lineTo(pt.dx, pt.dy);
      }
      canvas
        ..drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = b.width * 2.4
            ..color = b.color.withValues(alpha: a * 0.4)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
            ..strokeCap = StrokeCap.round,
        )
        ..drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = b.width
            ..color = Colors.white.withValues(alpha: a)
            ..strokeCap = StrokeCap.round,
        );
    }

    // Floating score text.
    for (final f in engine.floaters) {
      final a = (f.life / f.maxLife).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: f.text,
          style: TextStyle(
            fontSize: f.size,
            fontWeight: FontWeight.w900,
            color: f.color.withValues(alpha: a),
            shadows: [
              Shadow(color: Colors.black.withValues(alpha: a), blurRadius: 4),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(f.x - tp.width / 2, f.y - tp.height / 2));
    }

    canvas.restore();

    // Wrath full-screen flash overlay (not shaken).
    if (engine.wrathActive > 0) {
      final a = (engine.wrathActive / 1.4).clamp(0.0, 1.0) * 0.35;
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = ui.Gradient.radial(
            size.center(Offset.zero),
            size.longestSide * 0.7,
            [
              engine.god.glow.withValues(alpha: a),
              Colors.transparent,
            ],
          ),
      );
    }
  }

  double _easeOut(double t) {
    final x = t.clamp(0.0, 1.0);
    return 1 - (1 - x) * (1 - x);
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => false;
}
