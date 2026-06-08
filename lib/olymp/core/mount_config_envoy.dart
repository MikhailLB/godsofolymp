import 'dart:convert';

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
      return EnvoyDecision.failure('No endpoint configured');
    }

    try {
      final response = await mortalEnvoy
          .post(
            Uri.parse(OlympConfig.realmEndpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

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
      return EnvoyDecision.failure(err.toString());
    }
  }

  Future<String?> cachedVeilUrl() => _keeper.readVeilUrl();
}
