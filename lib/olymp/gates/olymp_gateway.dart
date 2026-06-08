import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../contracts/olymp_realm.dart';
import '../core/aether_probe.dart';
import '../core/archives_keeper.dart';
import '../core/attribution_courier.dart';
import '../core/herald_relay.dart';
import '../core/mount_config_envoy.dart';
import 'aether_broken_gate.dart';
import 'divine_realm_wrap.dart';
import 'herald_permission_gate.dart';
import 'oracle_veil.dart' deferred as veil;

// ============================================================
// OLYMP GATEWAY - boot screen + realm routing brain
// ============================================================
// State machine (see `_decide`):
//
//   veiled (first launch)
//     - no aether         -> AetherBrokenGate
//     - bring up courier  -> wait for attribution + deep link
//     - POST realm body   -> ok+url => mortalWorld + OracleVeil
//                          fail    => divineWorld + game
//
//   mortalWorld (returning gray user)
//     - no aether                -> AetherBrokenGate
//     - drained push URL exists  -> OracleVeil(pushUrl) [priority]
//     - else                     -> attempt re-POST (10s budget)
//                                   ok+url           => OracleVeil
//                                   fail + savedUrl => OracleVeil
//                                   fail no saved   => AetherBrokenGate
//
//   divineWorld (returning organic user)
//     - skip network entirely, jump straight into the game.
//
// Loading indicator: subtle four-stage progress bar painted as a
// gold capsule over the project background.
// ============================================================

enum _GateStage { drowsy, alert, scrying, ready }

class OlympGateway extends StatefulWidget {
  final ArchivesKeeper keeper;
  final AetherProbe probe;
  final AttributionCourier courier;
  final MountConfigEnvoy envoy;
  final HeraldRelay relay;

  const OlympGateway({
    super.key,
    required this.keeper,
    required this.probe,
    required this.courier,
    required this.envoy,
    required this.relay,
  });

  @override
  State<OlympGateway> createState() => _OlympGatewayState();
}

class _OlympGatewayState extends State<OlympGateway>
    with SingleTickerProviderStateMixin {
  _GateStage _stage = _GateStage.drowsy;
  bool _routed = false;
  late final AnimationController _glow;

  @override
  void initState() {
    super.initState();
    _glow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat(reverse: true);
    _decide();
  }

  @override
  void dispose() {
    widget.relay.onTokenRotated = null;
    _glow.dispose();
    super.dispose();
  }

  void _stageTo(_GateStage stage) {
    if (mounted) setState(() => _stage = stage);
  }

  Future<void> _decide() async {
    widget.relay.onTokenRotated = _onTokenRotated;
    await widget.relay.ignite().catchError((_) {});
    _stageTo(_GateStage.alert);

    final realm = widget.keeper.currentRealm();
    switch (realm) {
      case OlympRealm.divineWorld:
        await Future.delayed(const Duration(milliseconds: 600));
        _stageTo(_GateStage.ready);
        await Future.delayed(const Duration(milliseconds: 400));
        _goToGame();
        return;

      case OlympRealm.mortalWorld:
        await _resumeMortal();
        return;

      case OlympRealm.veiled:
        await _firstLook();
        return;
    }
  }

  Future<void> _firstLook() async {
    final connected = await widget.probe.hasOpenAether();
    if (!connected) {
      _goBroken();
      return;
    }
    _stageTo(_GateStage.scrying);

    await widget.courier.launch();
    await Future.wait([
      widget.courier.awaitInstallSignal(),
      widget.courier.awaitDeepLinkSignal(),
    ]);

    final locale = Platform.localeName.replaceAll('-', '_');
    final body = await widget.courier.buildRealmPayload(
      locale: locale,
      pushToken: widget.relay.courierToken,
    );
    final decision = await widget.envoy.dispatch(body);

    if (decision.ok && decision.veilUrl != null) {
      if (kDebugMode) {
        debugPrint('[Gateway] decision: mortalWorld -> ${decision.veilUrl}');
      }
      await widget.keeper.recordRealm(OlympRealm.mortalWorld);
      _stageTo(_GateStage.ready);
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      _enterVeil(decision.veilUrl!);
    } else {
      if (kDebugMode) {
        debugPrint('[Gateway] decision: divineWorld '
            '(ok=${decision.ok}, note=${decision.note})');
      }
      await widget.keeper.recordRealm(OlympRealm.divineWorld);
      _stageTo(_GateStage.ready);
      await Future.delayed(const Duration(milliseconds: 400));
      _goToGame();
    }
  }

  Future<void> _resumeMortal() async {
    final connected = await widget.probe.hasOpenAether();
    if (!connected) {
      _stageTo(_GateStage.ready);
      await Future.delayed(const Duration(milliseconds: 300));
      _goBroken();
      return;
    }

    final pushUrl = await widget.keeper.drainCarriedPushUrl();
    if (pushUrl != null) {
      _stageTo(_GateStage.ready);
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      _enterVeil(pushUrl);
      return;
    }

    _stageTo(_GateStage.scrying);
    await widget.courier.launch();
    await Future.wait([
      widget.courier.awaitInstallSignal(
          hardTimeout: const Duration(seconds: 10)),
      widget.courier.awaitDeepLinkSignal(),
    ]);

    final locale = Platform.localeName.replaceAll('-', '_');
    final body = await widget.courier.buildRealmPayload(
      locale: locale,
      pushToken: widget.relay.courierToken,
    );
    final decision = await widget.envoy.dispatch(body);

    _stageTo(_GateStage.ready);
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    if (decision.ok && decision.veilUrl != null) {
      _enterVeil(decision.veilUrl!);
      return;
    }

    final cached = await widget.envoy.cachedVeilUrl();
    if (cached != null && cached.isNotEmpty) {
      _enterVeil(cached);
    } else {
      _goBroken();
    }
  }

  void _onTokenRotated(String token) async {
    final locale = Platform.localeName.replaceAll('-', '_');
    final body = await widget.courier.buildRealmPayload(
      locale: locale,
      pushToken: token,
    );
    widget.envoy.dispatch(body);
  }

  Future<void> _enterVeil(String url) async {
    if (_routed) return;
    _routed = true;
    await veil.loadLibrary();
    await veil.awakenVeilEngine();
    if (!mounted) return;

    if (widget.keeper.shouldOfferHeraldGate()) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => HeraldPermissionGate(
            keeper: widget.keeper,
            relay: widget.relay,
            probe: widget.probe,
            veilUrl: url,
          ),
        ),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => veil.OracleVeil(
            startUrl: url,
            keeper: widget.keeper,
            relay: widget.relay,
            probe: widget.probe,
          ),
        ),
      );
    }
  }

  void _goBroken() {
    if (_routed) return;
    _routed = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => AetherBrokenGate(
          retryBuilder: (_) => OlympGateway(
            keeper: widget.keeper,
            probe: widget.probe,
            courier: widget.courier,
            envoy: widget.envoy,
            relay: widget.relay,
          ),
        ),
      ),
    );
  }

  void _goToGame() {
    if (_routed) return;
    _routed = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const DivineRealmWrap()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final asset = isLandscape
        ? 'assets/images/Horizontal_Loading_Screen.webp'
        : 'assets/images/Vertical_Loading_Screen.webp';

    final progress = switch (_stage) {
      _GateStage.drowsy => 0.08,
      _GateStage.alert => 0.32,
      _GateStage.scrying => 0.68,
      _GateStage.ready => 1.0,
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, _) {},
      child: Scaffold(
        backgroundColor: const Color(0xFF0B1A3A),
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              asset,
              fit: BoxFit.cover,
              width: size.width,
              height: size.height,
              errorBuilder: (_, _, _) =>
                  const ColoredBox(color: Color(0xFF0B1A3A)),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: MediaQuery.of(context).padding.bottom +
                  (isLandscape ? 32 : 64),
              child: Center(
                child: SizedBox(
                  width: isLandscape ? size.width * 0.42 : size.width * 0.72,
                  child: _RuneBar(progress: progress, animation: _glow),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RuneBar extends StatelessWidget {
  final double progress;
  final AnimationController animation;

  const _RuneBar({required this.progress, required this.animation});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, _) {
        final glow = 0.35 + animation.value * 0.45;
        return Container(
          height: 18,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(40),
            border: Border.all(
              color: const Color(0xFFFFE7A1).withValues(alpha: 0.55),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFFB400).withValues(alpha: glow * 0.5),
                blurRadius: 16,
                spreadRadius: 1,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(40),
            child: Stack(
              children: [
                TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  tween: Tween(begin: 0.05, end: progress),
                  builder: (_, value, _) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: value.clamp(0.0, 1.0),
                        heightFactor: 1.0,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFFFFE08A),
                                Color(0xFFFFB400),
                                Color(0xFFE07A00),
                              ],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
