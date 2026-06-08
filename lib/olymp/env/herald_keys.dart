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
  // TODO: paste bytes from tool/encode_keys.dart.
  const data = <int>[];
  if (data.isEmpty) return '';
  return unveil(data);
}

/// Decoded Firebase messaging project number (sender id).
String resolveSanctumProject() {
  // TODO: paste bytes from tool/encode_keys.dart.
  const data = <int>[];
  if (data.isEmpty) return '';
  return unveil(data);
}

/// Build the AppsFlyer GCD retry endpoint.
/// Used when the first attribution callback returns Organic.
/// Format: `<host><path>?app_id=<appId>&device_id=<deviceId>`.
String resolveCourierFallbackUrl(String appId, String deviceId) {
  // TODO: paste host bytes from tool/encode_keys.dart.
  const host = <int>[];
  // TODO: paste path bytes from tool/encode_keys.dart.
  const path = <int>[];
  if (host.isEmpty) return '';
  return '${unveil(host)}${unveil(path)}?app_id=$appId&device_id=$deviceId';
}

/// Encoded browser version fragments used by the synthesised
/// device User-Agent. Provisioned alongside the keys above.
String resolveChromeFragment() {
  // TODO: paste bytes from tool/encode_keys.dart.
  const data = <int>[];
  if (data.isEmpty) return '';
  return unveil(data);
}

String resolveWebkitFragment() {
  // TODO: paste bytes from tool/encode_keys.dart.
  const data = <int>[];
  if (data.isEmpty) return '';
  return unveil(data);
}
