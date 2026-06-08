import '../cipher/obscure.dart';

// ============================================================
// ENVOY ENDPOINT - obfuscated remote-config URL resolver
// ============================================================
// The Olymp gateway POSTs the attribution body to this URL and
// reads back the realm decision (mortal world / divine world).
// Plaintext domain never lives in the binary - paste the bytes
// produced by `dart run tool/encode_keys.dart` below.
// ============================================================

/// Decoded full URL for the realm-decision POST endpoint.
/// Returns an empty string while no payload is provisioned.
String resolveEnvoyUrl() {
  // TODO: paste host bytes from tool/encode_keys.dart.
  const host = <int>[];
  // TODO: paste path bytes from tool/encode_keys.dart.
  const path = <int>[];
  if (host.isEmpty) return '';
  return unveil(host) + unveil(path);
}
