import 'package:flutter/material.dart';

/// Full-bleed background image with a readability gradient on top.
class OlympBackground extends StatelessWidget {
  const OlympBackground({
    super.key,
    required this.image,
    required this.child,
    this.darken = 0.45,
    this.alignment = Alignment.center,
  });

  final String image;
  final Widget child;
  final double darken;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(image, fit: BoxFit.cover, alignment: alignment),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: darken * 0.8),
                Colors.black.withValues(alpha: darken * 0.3),
                Colors.black.withValues(alpha: darken * 1.1),
              ],
              stops: const [0, 0.45, 1],
            ),
          ),
        ),
        child,
      ],
    );
  }
}
