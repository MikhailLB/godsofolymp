import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

// ============================================================
// AETHER PROBE - "is there a real internet route?" checker
// ============================================================
// connectivity_plus alone reports the radio link, not whether
// packets actually reach the outside world. The probe does an
// additional short DNS lookup so captive portals / dropped DHCP
// leases do not pretend to be online.
// ============================================================

class AetherProbe {
  final Connectivity _radio = Connectivity();

  /// Returns `true` only when the device has a link AND can
  /// resolve a well-known host inside 3 seconds.
  Future<bool> hasOpenAether() async {
    final transports = await _radio.checkConnectivity();
    final hasLink = transports.any((t) => t != ConnectivityResult.none);
    if (!hasLink) return false;

    try {
      final hosts = await InternetAddress.lookup('cloudflare.com')
          .timeout(const Duration(seconds: 3));
      return hosts.isNotEmpty && hosts.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Cheap, sync-ish "do we still have a link?" used by the WebView
  /// connectivity listener (no DNS round-trip).
  Future<bool> hasAnyLink() async {
    final transports = await _radio.checkConnectivity();
    return transports.any((t) => t != ConnectivityResult.none);
  }

  Stream<List<ConnectivityResult>> get aetherStream =>
      _radio.onConnectivityChanged;
}
