import 'package:flutter/material.dart';

// ============================================================
// AETHER BROKEN GATE - "no internet" screen with custom art
// ============================================================
// Uses the project-specific full-screen art for portrait and
// landscape; overlays a custom-styled retry button as a
// Positioned widget near the bottom.
// ============================================================

const String _kPortraitArt = 'assets/images/Vertical_NoWifi_Screen.webp';
const String _kLandscapeArt = 'assets/images/Horizontal_NoWifi_Screen.webp';

class AetherBrokenGate extends StatefulWidget {
  final WidgetBuilder retryBuilder;

  const AetherBrokenGate({super.key, required this.retryBuilder});

  @override
  State<AetherBrokenGate> createState() => _AetherBrokenGateState();
}

class _AetherBrokenGateState extends State<AetherBrokenGate>
    with TickerProviderStateMixin {
  bool _restoring = false;
  late final AnimationController _pulseCtrl;
  late final AnimationController _pressCtrl;
  late final Animation<double> _pressScale;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
    _pressScale = Tween<double>(begin: 1.0, end: 0.93).animate(
      CurvedAnimation(parent: _pressCtrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _pressCtrl.dispose();
    super.dispose();
  }

  Future<void> _retry() async {
    if (_restoring) return;
    await _pressCtrl.forward();
    await _pressCtrl.reverse();
    setState(() => _restoring = true);
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: widget.retryBuilder),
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
        backgroundColor: const Color(0xFF0B1A3A),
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
            Positioned(
              left: isLandscape ? size.width * 0.28 : size.width * 0.08,
              right: isLandscape ? size.width * 0.28 : size.width * 0.08,
              bottom: isLandscape
                  ? size.height * 0.08
                  : size.height * 0.075,
              child: ScaleTransition(
                scale: _pressScale,
                child: _ThunderButton(
                  animation: _pulseCtrl,
                  isBusy: _restoring,
                  onTap: _retry,
                  label: _restoring ? 'Restoring aether...' : 'Retry',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThunderButton extends StatelessWidget {
  final AnimationController animation;
  final bool isBusy;
  final VoidCallback onTap;
  final String label;

  const _ThunderButton({
    required this.animation,
    required this.isBusy,
    required this.onTap,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, _) {
        final glow = 0.35 + animation.value * 0.45;
        return GestureDetector(
          onTap: isBusy ? null : onTap,
          child: Container(
            height: 62,
            decoration: BoxDecoration(
              gradient: isBusy
                  ? const LinearGradient(
                      colors: [Color(0xFF3A1F00), Color(0xFF1F0F00)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : const LinearGradient(
                      colors: [Color(0xFFFFD24A), Color(0xFFE07A00)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFFFFE7A1).withValues(alpha: 0.7),
                width: 1.5,
              ),
              boxShadow: isBusy
                  ? const []
                  : [
                      BoxShadow(
                        color:
                            const Color(0xFFFFB400).withValues(alpha: glow),
                        blurRadius: 22,
                        spreadRadius: 1,
                        offset: const Offset(0, 6),
                      ),
                      const BoxShadow(
                        color: Colors.black54,
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
            ),
            child: Center(
              child: isBusy
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFFFFD24A)),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Text(
                          label,
                          style: const TextStyle(
                            color: Color(0xFFFFE7A1),
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.bolt_rounded,
                            color: Color(0xFF1A0A00), size: 26),
                        const SizedBox(width: 10),
                        Text(
                          label.toUpperCase(),
                          style: const TextStyle(
                            color: Color(0xFF1A0A00),
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2.4,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}
