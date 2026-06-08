import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'olymp/core/aether_probe.dart';
import 'olymp/core/archives_keeper.dart';
import 'olymp/core/attribution_courier.dart';
import 'olymp/core/herald_relay.dart';
import 'olymp/core/mortal_http_envoy.dart';
import 'olymp/core/mount_config_envoy.dart';
import 'olymp_online.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    await FirebaseAppCheck.instance.activate(
      androidProvider: kDebugMode
          ? AndroidProvider.debug
          : AndroidProvider.playIntegrity,
    );
  } catch (_) {
    // Firebase may be unconfigured locally - keep the app usable.
  }

  // The gray flow needs both orientations so the loading, herald
  // gate, no-aether gate and oracle veil can rotate. The game
  // wrapper (DivineRealmWrap) restricts back to portrait when it
  // enters the divine realm.
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  await mortalEnvoy.awaken();

  final keeper = ArchivesKeeper();
  await keeper.ignite();

  final probe = AetherProbe();
  final courier = AttributionCourier();
  final envoy = MountConfigEnvoy(keeper);
  final relay = HeraldRelay(keeper);

  runApp(OlympOnlineApp(
    keeper: keeper,
    probe: probe,
    courier: courier,
    envoy: envoy,
    relay: relay,
  ));
}
