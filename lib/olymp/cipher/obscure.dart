import 'dart:typed_data';

// ============================================================
// OBSCURE - per-binary string deobfuscator
// ============================================================
// Wraps a small XOR scheme over a project-unique seed phrase.
// Two binaries built from the same upstream template will
// produce completely different key material here, which means
// the byte arrays that hold encoded secrets are unique per
// project and unrecognisable across builds.
//
// Seed phrase for this Olymp build: "thunder42olymp" (14 ASCII
// chars). Do NOT change without regenerating every encoded
// payload using tool/encode_keys.dart.
// ============================================================

const List<int> _seedPhrase = <int>[
  0x74, 0x68, 0x75, 0x6E, 0x64, 0x65, 0x72,
  0x34, 0x32,
  0x6F, 0x6C, 0x79, 0x6D, 0x70,
];

const int _keyLength = 24;

Uint8List _forgeMask() {
  if (_seedPhrase.isEmpty) {
    return Uint8List(_keyLength);
  }
  var stamp = 0x9E3779B9;
  for (final byte in _seedPhrase) {
    stamp = ((stamp ^ byte) * 0x01000193) & 0xFFFFFFFF;
  }
  final mask = Uint8List(_keyLength);
  var state = stamp;
  for (var i = 0; i < _keyLength; i++) {
    state = (state * 22695477 + 1) & 0x7FFFFFFF;
    mask[i] = (state >> 7) & 0xFF;
  }
  return mask;
}

final Uint8List _mask = _forgeMask();

/// Restore a UTF-8 string from an XOR-encoded byte payload.
/// Use [tool/encode_keys.dart] to produce matching payloads.
String unveil(List<int> bytes) {
  if (bytes.isEmpty) return '';
  final out = Uint8List(bytes.length);
  for (var i = 0; i < bytes.length; i++) {
    out[i] = bytes[i] ^ _mask[i % _mask.length];
  }
  return String.fromCharCodes(out);
}
