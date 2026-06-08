// ignore_for_file: avoid_print
//
// Run with: `dart run tool/encode_keys.dart`
//
// Outputs XOR-encoded byte arrays compatible with
// `lib/olymp/cipher/obscure.dart`. Paste the arrays into the
// matching TODO slots inside `lib/olymp/env/...`.
//
// NEVER reproduce this transform in PowerShell - foreach loops
// overflow 32-bit integers on Windows and yield wrong bytes.

import 'dart:typed_data';

const List<int> _seedPhrase = <int>[
  0x74, 0x68, 0x75, 0x6E, 0x64, 0x65, 0x72,
  0x34, 0x32,
  0x6F, 0x6C, 0x79, 0x6D, 0x70,
];

const int _keyLength = 24;

Uint8List _forgeMask() {
  if (_seedPhrase.isEmpty) return Uint8List(_keyLength);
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

List<int> encode(String value) {
  final bytes = value.codeUnits;
  final out = List<int>.filled(bytes.length, 0);
  for (var i = 0; i < bytes.length; i++) {
    out[i] = bytes[i] ^ _mask[i % _mask.length];
  }
  return out;
}

String pretty(List<int> bytes) {
  final hex = bytes
      .map((b) => '0x${b.toRadixString(16).padLeft(2, '0').toUpperCase()}')
      .toList();
  final buffer = StringBuffer('const <int>[');
  for (var i = 0; i < hex.length; i++) {
    if (i % 12 == 0) buffer.write('\n  ');
    buffer.write(hex[i]);
    if (i != hex.length - 1) buffer.write(', ');
  }
  buffer.write('\n];');
  return buffer.toString();
}

void emit(String label, String plain) {
  print('// $label   <- "$plain"');
  print(pretty(encode(plain)));
  print('');
}

void main() {
  // -------------------------------------------------------
  // Edit the right-hand sides with the real values before
  // running, then paste the printed arrays into the matching
  // TODO slots inside lib/olymp/env/*.dart.
  // -------------------------------------------------------

  emit('envoy_endpoint.dart -> host', 'https://api.example.com');
  emit('envoy_endpoint.dart -> path', '/v1/olymp/realm');

  emit('herald_keys.dart -> resolveHeraldKey', 'CHANGE_ME_APPSFLYER_DEV_KEY');
  emit('herald_keys.dart -> resolveSanctumProject', '0000000000');

  emit('herald_keys.dart -> resolveCourierFallbackUrl host',
      'https://gcdsdk.appsflyer.com');
  emit('herald_keys.dart -> resolveCourierFallbackUrl path',
      '/install_data/v4.0/');

  emit('herald_keys.dart -> resolveChromeFragment', '131.0.6778.135');
  emit('herald_keys.dart -> resolveWebkitFragment', '605.1.15');
}
