import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../contracts/envoy_decision.dart';
import '../env/olymp_config.dart';
import 'archives_keeper.dart';
import 'mortal_http_envoy.dart';

// ============================================================
// MOUNT CONFIG ENVOY - realm decision POSTer
// ============================================================
// Sends the attribution body to OlympConfig.realmEndpoint and
// returns the parsed decision. Successful payloads (`ok == true`
// with a URL) are persisted via ArchivesKeeper so the gateway
// can use the cached URL on later launches if the network is
// missing or the server is misbehaving.
// ============================================================

class MountConfigEnvoy {
  final ArchivesKeeper _keeper;

  MountConfigEnvoy(this._keeper);

  Future<EnvoyDecision> dispatch(Map<String, dynamic> body) async {
    if (OlympConfig.realmEndpoint.isEmpty) {
      if (kDebugMode) {
        debugPrint('[Envoy] realmEndpoint is empty - check env/envoy_endpoint.dart');
      }
      return EnvoyDecision.failure('No endpoint configured');
    }

    if (kDebugMode) {
      debugPrint('[Envoy] POST ${OlympConfig.realmEndpoint}');
      debugPrint('[Envoy] body keys: ${body.keys.toList()}');
    }

    try {
      final response = await mortalEnvoy
          .post(
            Uri.parse(OlympConfig.realmEndpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      if (kDebugMode) {
        debugPrint('[Envoy] HTTP ${response.statusCode}');
        final preview = response.body.length > 600
            ? '${response.body.substring(0, 600)}...'
            : response.body;
        debugPrint('[Envoy] body: $preview');
      }

      if (response.statusCode != 200) {
        return EnvoyDecision.failure('HTTP ${response.statusCode}');
      }

      final parsed = jsonDecode(response.body) as Map<String, dynamic>;
      final decision = EnvoyDecision.fromJson(parsed);

      if (decision.ok && decision.veilUrl != null) {
        await _keeper.rememberVeilUrl(decision.veilUrl!);
        if (decision.expiresAt != null) {
          await _keeper.rememberVeilExpiry(decision.expiresAt!);
        }
      }
      return decision;
    } catch (err) {
      if (kDebugMode) debugPrint('[Envoy] dispatch failed: $err');
      return EnvoyDecision.failure(err.toString());
    }
  }

  Future<String?> cachedVeilUrl() => _keeper.readVeilUrl();
}
