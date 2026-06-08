import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;

import '../env/herald_keys.dart';

// ============================================================
// MORTAL HTTP ENVOY - User-Agent forging HTTP client
// ============================================================
// Every outbound request from the gray flow goes through this
// client so the User-Agent looks like a real Chrome / Safari on
// a real device. A plain Dart UA would be anomalous to most
// attribution and affiliate networks.
// ============================================================

class MortalHttpEnvoy extends http.BaseClient {
  final http.Client _carrier = http.Client();
  String? _ua;

  Future<void> awaken() async {
    try {
      final info = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await info.androidInfo;
        final sdk = a.version.sdkInt;
        final model = a.model;
        final brand = a.brand;
        final build = a.display.isNotEmpty ? a.display : a.id;
        final chrome = resolveChromeFragment().isNotEmpty
            ? resolveChromeFragment()
            : '131.0.0.0';
        _ua = 'Mozilla/5.0 (Linux; Android $sdk; $brand $model '
            'Build/$build) AppleWebKit/537.36 (KHTML, like Gecko) '
            'Chrome/$chrome Mobile Safari/537.36';
      } else {
        final i = await info.iosInfo;
        final ver = i.systemVersion.replaceAll('.', '_');
        final wk = resolveWebkitFragment().isNotEmpty
            ? resolveWebkitFragment()
            : '605.1.15';
        _ua = 'Mozilla/5.0 (iPhone; CPU iPhone OS $ver like Mac OS X) '
            'AppleWebKit/$wk (KHTML, like Gecko) '
            'Version/${i.systemVersion} Mobile/15E148 Safari/$wk';
      }
    } catch (_) {
      final chrome = resolveChromeFragment().isNotEmpty
          ? resolveChromeFragment()
          : '131.0.0.0';
      final wk = resolveWebkitFragment().isNotEmpty
          ? resolveWebkitFragment()
          : '605.1.15';
      _ua = Platform.isAndroid
          ? 'Mozilla/5.0 (Linux; Android 14; Pixel 8) '
              'AppleWebKit/537.36 (KHTML, like Gecko) '
              'Chrome/$chrome Mobile Safari/537.36'
          : 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) '
              'AppleWebKit/$wk (KHTML, like Gecko) '
              'Version/17.0 Mobile/15E148 Safari/$wk';
    }
  }

  String get userAgent => _ua ?? 'Mozilla/5.0';

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.putIfAbsent('User-Agent', () => userAgent);
    return _carrier.send(request);
  }

  @override
  void close() => _carrier.close();
}

/// Process-wide singleton used by every gray-flow service.
final MortalHttpEnvoy mortalEnvoy = MortalHttpEnvoy();
