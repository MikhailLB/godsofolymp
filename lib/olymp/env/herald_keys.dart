import '../cipher/obscure.dart';

// ============================================================
// HERALD KEYS - obfuscated analytics + push credentials
// ============================================================
// AppsFlyer Dev Key and Firebase project number live here as
// XOR-encoded byte arrays. Always regenerate via
// `dart run tool/encode_keys.dart` after changing the seed in
// obscure.dart - PowerShell foreach loops overflow at 32 bits
// on Windows and produce wrong bytes.
// ============================================================

/// Decoded AppsFlyer Dev Key.
String resolveHeraldKey() {
  const data = <int>[
    0x2A, 0x88, 0x42, 0xBB, 0xF8, 0x31, 0x5D, 0x4B, 0xA5, 0x60, 0x02, 0x6F,
    0x83, 0xFF, 0x73, 0x8D, 0x09, 0xF0, 0xB3, 0xED, 0xAD, 0x7C,
  ];
  if (data.isEmpty) return '';
  return unveil(data);
}

/// Decoded Firebase messaging project number (sender id).
String resolveSanctumProject() {
  const data = <int>[
    0x55, 0xDB, 0x47, 0xE5, 0xBE, 0x69, 0x5B, 0x34, 0xFC, 0x3D, 0x79, 0x30,
  ];
  if (data.isEmpty) return '';
  return unveil(data);
}

/// Build the AppsFlyer GCD retry endpoint.
/// Used when the first attribution callback returns Organic.
/// Format: `<host><path>?app_id=<appId>&device_id=<deviceId>`.
String resolveCourierFallbackUrl(String appId, String deviceId) {
  const host = <int>[
    0x09, 0x9D, 0x01, 0xA4, 0xFE, 0x60, 0x47, 0x2A, 0xAA, 0x6A, 0x28, 0x72,
    0x9F, 0xC4, 0x16, 0xDE, 0x1C, 0xF4, 0xB6, 0xDE, 0x96, 0x46, 0x6E, 0x91,
    0x4F, 0x8A, 0x1A, 0xB9,
  ];
  const path = <int>[
    0x4E, 0x80, 0x1B, 0xA7, 0xF9, 0x3B, 0x04, 0x69, 0x92, 0x6D, 0x2D, 0x75,
    0x9A, 0x80, 0x4E, 0x8B, 0x42, 0xB4, 0xEA,
  ];
  if (host.isEmpty) return '';
  return '${unveil(host)}${unveil(path)}?app_id=$appId&device_id=$deviceId';
}

/// Encoded browser version fragments used by the synthesised
/// device User-Agent.
String resolveChromeFragment() {
  const data = <int>[
    0x50, 0xDA, 0x44, 0xFA, 0xBD, 0x74, 0x5E, 0x32, 0xFA, 0x31, 0x62, 0x30,
    0xC8, 0x9A,
  ];
  if (data.isEmpty) return '';
  return unveil(data);
}

String resolveWebkitFragment() {
  const data = <int>[
    0x57, 0xD9, 0x40, 0xFA, 0xBC, 0x74, 0x59, 0x30,
  ];
  if (data.isEmpty) return '';
  return unveil(data);
}
