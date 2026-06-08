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
String resolveEnvoyUrl() {
  const host = <int>[
    0x09, 0x9D, 0x01, 0xA4, 0xFE, 0x60, 0x47, 0x2A, 0xAA, 0x66, 0x28, 0x72,
    0x94, 0xC9, 0x57, 0xD3, 0x15, 0xE9, 0xB5, 0x96, 0x99, 0x50, 0x66,
  ];
  const path = <int>[
    0x4E, 0x8A, 0x1A, 0xBA, 0xEB, 0x33, 0x0F, 0x2B, 0xBD, 0x61, 0x3C,
  ];
  if (host.isEmpty) return '';
  return unveil(host) + unveil(path);
}
