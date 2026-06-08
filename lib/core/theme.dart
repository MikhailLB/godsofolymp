import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Shared visual language: Olympian gold on deep storm-blue.
class AppColors {
  AppColors._();

  static const Color gold = Color(0xFFF2C14E);
  static const Color goldDeep = Color(0xFFB8860B);
  static const Color goldLight = Color(0xFFFFE9A8);
  static const Color skyBlue = Color(0xFF4FC3F7);
  static const Color deepNavy = Color(0xFF0B1A3A);
  static const Color midNavy = Color(0xFF14274E);
  static const Color panel = Color(0xCC0C1730);
  static const Color danger = Color(0xFFE2495A);
  static const Color heart = Color(0xFFE2495A);
  static const Color textLight = Color(0xFFEAF2FF);
}

class AppText {
  AppText._();

  static TextStyle title(double size, {Color? color}) => GoogleFonts.cinzelDecorative(
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: color ?? AppColors.goldLight,
        height: 1.05,
        shadows: const [
          Shadow(color: Colors.black87, blurRadius: 10, offset: Offset(0, 3)),
        ],
      );

  static TextStyle heading(double size, {Color? color}) => GoogleFonts.cinzel(
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: color ?? AppColors.goldLight,
        letterSpacing: 1.2,
        shadows: const [
          Shadow(color: Colors.black87, blurRadius: 8, offset: Offset(0, 2)),
        ],
      );

  static TextStyle body(double size, {Color? color, FontWeight? weight}) => GoogleFonts.spectral(
        fontSize: size,
        fontWeight: weight ?? FontWeight.w500,
        color: color ?? AppColors.textLight,
        height: 1.3,
      );

  static TextStyle number(double size, {Color? color}) => GoogleFonts.cinzel(
        fontSize: size,
        fontWeight: FontWeight.w800,
        color: color ?? Colors.white,
        shadows: const [
          Shadow(color: Colors.black, blurRadius: 6, offset: Offset(0, 2)),
        ],
      );
}

/// A reusable gilded button used across menus.
class GoldButton extends StatefulWidget {
  const GoldButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.width,
    this.height = 60,
    this.enabled = true,
    this.color,
    this.fontSize = 20,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final double? width;
  final double height;
  final bool enabled;
  final Color? color;
  final double fontSize;

  @override
  State<GoldButton> createState() => _GoldButtonState();
}

class _GoldButtonState extends State<GoldButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final base = widget.color ?? AppColors.gold;
    final enabled = widget.enabled;
    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: enabled ? (_) => setState(() => _down = false) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTap: enabled ? widget.onTap : null,
      child: AnimatedScale(
        scale: _down ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Container(
          width: widget.width,
          height: widget.height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: enabled
                  ? [base, AppColors.goldDeep]
                  : [Colors.grey.shade600, Colors.grey.shade800],
            ),
            border: Border.all(
              color: enabled ? AppColors.goldLight : Colors.grey.shade500,
              width: 2,
            ),
            boxShadow: [
              if (enabled)
                BoxShadow(
                  color: base.withValues(alpha: 0.45),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
              const BoxShadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null)
                Icon(widget.icon, color: const Color(0xFF3A2A06), size: widget.fontSize + 4),
              if (widget.icon != null && widget.label.isNotEmpty)
                const SizedBox(width: 8),
              if (widget.label.isNotEmpty)
                Flexible(
                  child: Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cinzel(
                      fontSize: widget.fontSize,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF3A2A06),
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Semi-transparent ornate panel.
class OlympPanel extends StatelessWidget {
  const OlympPanel({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.65), width: 2),
        boxShadow: const [BoxShadow(color: Colors.black87, blurRadius: 24, spreadRadius: 2)],
      ),
      child: child,
    );
  }
}

/// A small circular icon button (close, back, settings...).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({super.key, required this.icon, required this.onTap, this.size = 46});
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.panel,
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.7), width: 2),
          boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 8)],
        ),
        child: Icon(icon, color: AppColors.goldLight, size: size * 0.5),
      ),
    );
  }
}
