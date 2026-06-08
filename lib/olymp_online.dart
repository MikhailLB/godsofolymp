import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'olymp/core/aether_probe.dart';
import 'olymp/core/archives_keeper.dart';
import 'olymp/core/attribution_courier.dart';
import 'olymp/core/herald_relay.dart';
import 'olymp/core/mount_config_envoy.dart';
import 'olymp/gates/olymp_gateway.dart';

/// Root MaterialApp for the merged white/gray Gods of Olymp build.
/// The gateway boots first and routes to either the oracle veil
/// or the divine realm (game) based on the realm decision.
class OlympOnlineApp extends StatelessWidget {
  final ArchivesKeeper keeper;
  final AetherProbe probe;
  final AttributionCourier courier;
  final MountConfigEnvoy envoy;
  final HeraldRelay relay;

  const OlympOnlineApp({
    super.key,
    required this.keeper,
    required this.probe,
    required this.courier,
    required this.envoy,
    required this.relay,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gods of Olymp',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.deepNavy,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.gold,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: OlympGateway(
        keeper: keeper,
        probe: probe,
        courier: courier,
        envoy: envoy,
        relay: relay,
      ),
    );
  }
}
