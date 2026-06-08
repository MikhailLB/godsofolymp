import 'package:flutter/material.dart';

import '../core/aether_probe.dart';
import '../core/archives_keeper.dart';
import '../core/herald_relay.dart';
import '../env/olymp_config.dart';
import 'oracle_veil.dart' deferred as veil;

// ============================================================
// HERALD PERMISSION GATE - push opt-in promo with art bg
// ============================================================
// Uses the project-specific Notifications artwork (portrait and
// landscape). Overlays an Accept (chiselled gold) and Skip
// (subdued white) button stack near the bottom.
// ============================================================

const String _kPortraitArt =
    'assets/images/Vertical_Notifications_Screen.webp';
const String _kLandscapeArt =
    'assets/images/Horizontal_Notifications_Screen.webp';

class HeraldPermissionGate extends StatefulWidget {
  final ArchivesKeeper keeper;
  final HeraldRelay relay;
  final AetherProbe probe;
  final String veilUrl;

  const HeraldPermissionGate({
    super.key,
    required this.keeper,
    required this.relay,
    required this.probe,
    required this.veilUrl,
  });

  @override
  State<HeraldPermissionGate> createState() => _HeraldPermissionGateState();
}

class _HeraldPermissionGateState extends State<HeraldPermissionGate> {
  bool _busy = false;

  Future<void> _onAccept() async {
    if (_busy) return;
    setState(() => _busy = true);
    final granted = await widget.relay.petitionPermission();
    if (!mounted) return;
    if (!granted) {
      final until =
          DateTime.now().millisecondsSinceEpoch ~/ 1000 +
              OlympConfig.heraldSkipCooldown;
      await widget.keeper.rememberHeraldSkip(until);
    }
    if (!mounted) return;
    _enterVeil();
  }

  Future<void> _onSkip() async {
    if (_busy) return;
    setState(() => _busy = true);
    final until = DateTime.now().millisecondsSinceEpoch ~/ 1000 +
        OlympConfig.heraldSkipCooldown;
    await widget.keeper.rememberHeraldSkip(until);
    if (!mounted) return;
    _enterVeil();
  }

  Future<void> _enterVeil() async {
    await veil.loadLibrary();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => veil.OracleVeil(
          startUrl: widget.veilUrl,
          keeper: widget.keeper,
          relay: widget.relay,
          probe: widget.probe,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, _) {},
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              isLandscape ? _kLandscapeArt : _kPortraitArt,
              fit: BoxFit.cover,
              width: size.width,
              height: size.height,
              errorBuilder: (_, _, _) =>
                  const ColoredBox(color: Color(0xFF0B1A3A)),
            ),
            if (!isLandscape)
              Positioned(
                left: size.width * 0.09,
                right: size.width * 0.09,
                bottom: size.height * 0.07,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _AcceptBolt(
                      label: 'Allow',
                      onTap: _busy ? null : _onAccept,
                    ),
                    const SizedBox(height: 16),
                    _SkipText(
                      label: 'Skip',
                      onTap: _busy ? null : _onSkip,
                    ),
                  ],
                ),
              )
            else
              Positioned(
                left: 0,
                right: 0,
                bottom: size.height * 0.07,
                child: Center(
                  child: SizedBox(
                    width: size.width * 0.34,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _AcceptBolt(
                          label: 'Allow',
                          onTap: _busy ? null : _onAccept,
                          compact: true,
                        ),
                        const SizedBox(height: 8),
                        _SkipText(
                          label: 'Skip',
                          onTap: _busy ? null : _onSkip,
                          compact: true,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AcceptBolt extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final bool compact;

  const _AcceptBolt({
    required this.label,
    required this.onTap,
    this.compact = false,
  });

  @override
  State<_AcceptBolt> createState() => _AcceptBoltState();
}

class _AcceptBoltState extends State<_AcceptBolt>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _glow;

  @override
  void initState() {
    super.initState();
    _glow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onTap == null;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap?.call();
      },
      child: AnimatedBuilder(
        animation: _glow,
        builder: (_, _) {
          final glow = 0.32 + _glow.value * 0.55;
          return AnimatedScale(
            scale: _pressed ? 0.95 : 1.0,
            duration: const Duration(milliseconds: 90),
            child: Container(
              padding: EdgeInsets.symmetric(
                vertical: widget.compact ? 12 : 18,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: disabled
                      ? const [Color(0xFF8A6E2E), Color(0xFF6B5320)]
                      : _pressed
                          ? const [Color(0xFFE0A300), Color(0xFFAA6800)]
                          : const [Color(0xFFFFE08A), Color(0xFFE07A00)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: const Color(0xFFFFE7A1).withValues(alpha: 0.75),
                  width: 1.4,
                ),
                boxShadow: disabled
                    ? const []
                    : [
                        BoxShadow(
                          color:
                              const Color(0xFFFFB400).withValues(alpha: glow),
                          blurRadius: 24,
                          spreadRadius: 2,
                          offset: const Offset(0, 6),
                        ),
                        const BoxShadow(
                          color: Colors.black54,
                          blurRadius: 8,
                          offset: Offset(0, 4),
                        ),
                      ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.bolt_rounded,
                    color: const Color(0xFF1A0A00),
                    size: widget.compact ? 22 : 28,
                  ),
                  SizedBox(width: widget.compact ? 6 : 10),
                  Text(
                    widget.label,
                    style: TextStyle(
                      color: const Color(0xFF1A0A00),
                      fontSize: widget.compact ? 15 : 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SkipText extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final bool compact;

  const _SkipText({
    required this.label,
    required this.onTap,
    this.compact = false,
  });

  @override
  State<_SkipText> createState() => _SkipTextState();
}

class _SkipTextState extends State<_SkipText> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onTap == null;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap?.call();
      },
      child: AnimatedOpacity(
        opacity: disabled ? 0.4 : (_pressed ? 0.55 : 0.9),
        duration: const Duration(milliseconds: 90),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: widget.compact ? 4 : 8),
          child: Text(
            widget.label,
            style: TextStyle(
              color: const Color(0xFFEDE2C2),
              fontSize: widget.compact ? 14 : 18,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              shadows: const [
                Shadow(
                  color: Colors.black87,
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
