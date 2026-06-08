import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/foundation.dart';

import '../env/herald_keys.dart';
import '../env/olymp_config.dart';
import 'mortal_http_envoy.dart';

// ============================================================
// ATTRIBUTION COURIER - AppsFlyer wrapper
// ============================================================
// Manages the AppsFlyer SDK lifecycle and assembles the JSON
// body posted to the realm decision endpoint.
//
// Three callbacks are wired up:
//   * onInstallConversionData  - first-launch attribution
//   * onAppOpenAttribution     - returning-launch attribution
//   * onDeepLinking            - OneLink / UDL deep links
//
// Organic false-positive mitigation:
//   When the first install callback returns `af_status == Organic`
//   we delay `OlympConfig.courierRetryDelay` seconds and call the
//   GCD endpoint directly with a Bearer token. The newer payload
//   wins. This catches the well-known AppsFlyer SDK race where
//   paid installs are mis-flagged as organic.
// ============================================================

class AttributionCourier {
  AppsflyerSdk? _sdk;

  Map<String, dynamic>? _installPayload;
  Map<String, dynamic>? _deepLinkPayload;
  Map<String, dynamic>? _openPayload;

  final Completer<Map<String, dynamic>> _installSignal = Completer();
  final Completer<void> _deepLinkSignal = Completer();

  bool _started = false;

  Future<void> launch() async {
    if (_started) return;
    _started = true;

    final options = AppsFlyerOptions(
      afDevKey: OlympConfig.heraldDevKey,
      appId: OlympConfig.iosStoreId,
      showDebug: kDebugMode,
      timeToWaitForATTUserAuthorization: 10,
    );

    _sdk = AppsflyerSdk(options);

    _sdk!.onInstallConversionData((data) async {
      final raw = data is Map<String, dynamic> ? data : <String, dynamic>{};
      final payload = (raw['payload'] is Map<String, dynamic>
              ? raw['payload'] as Map<String, dynamic>
              : raw)
          .cast<String, dynamic>();
      if (kDebugMode) {
        debugPrint('[Courier] onInstallConversionData: $payload');
      }

      if (payload['af_status'] == 'Organic') {
        await Future<void>.delayed(
            Duration(seconds: OlympConfig.courierRetryDelay));
        final fresh = await _replayConversion();
        _installPayload = fresh ?? payload;
      } else {
        _installPayload = payload;
      }

      if (!_installSignal.isCompleted) {
        _installSignal.complete(_installPayload ?? <String, dynamic>{});
      }
    });

    _sdk!.onAppOpenAttribution((data) {
      final raw = data is Map<String, dynamic> ? data : <String, dynamic>{};
      final payload = (raw['payload'] is Map<String, dynamic>
              ? raw['payload'] as Map<String, dynamic>
              : raw)
          .cast<String, dynamic>();
      _openPayload = payload;
    });

    _sdk!.onDeepLinking((result) {
      try {
        final link = result.deepLink;
        if (link != null) {
          final ce = link.clickEvent;
          if (ce.isNotEmpty) {
            _deepLinkPayload = ce.cast<String, dynamic>();
          }
        }
      } catch (_) {}
      if (!_deepLinkSignal.isCompleted) {
        _deepLinkSignal.complete();
      }
    });

    try {
      await _sdk!.initSdk(
        registerConversionDataCallback: true,
        registerOnAppOpenAttributionCallback: true,
        registerOnDeepLinkingCallback: true,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[Courier] initSdk failed: $e');
    }
  }

  /// AppsFlyer GCD fallback - second chance to fetch the real
  /// attribution after a false-organic first callback.
  Future<Map<String, dynamic>?> _replayConversion() async {
    try {
      final uid = await readCourierId();
      if (uid == null || uid.isEmpty) return null;
      final appId = Platform.isIOS
          ? OlympConfig.iosStoreId
          : OlympConfig.mortalBundle;
      final url = resolveCourierFallbackUrl(appId, uid);
      if (url.isEmpty) return null;

      final resp = await mortalEnvoy.get(
        Uri.parse(url),
        headers: {
          'authorization': 'Bearer ${OlympConfig.heraldDevKey}',
        },
      ).timeout(const Duration(seconds: 10));

      if (resp.statusCode != 200) return null;
      final decoded = jsonDecode(resp.body);
      if (decoded is Map<String, dynamic>) return decoded;
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Waits up to [hardTimeout] for the install conversion data.
  /// Returns an empty map on timeout so the flow can proceed.
  Future<Map<String, dynamic>> awaitInstallSignal({
    Duration hardTimeout = const Duration(seconds: 30),
  }) {
    return _installSignal.future.timeout(
      hardTimeout,
      onTimeout: () => <String, dynamic>{},
    );
  }

  Future<void> awaitDeepLinkSignal({
    Duration hardTimeout = const Duration(seconds: 5),
  }) async {
    await _deepLinkSignal.future.timeout(hardTimeout, onTimeout: () {});
  }

  /// AppsFlyer install UID (`getAppsFlyerUID`). May be null when
  /// the SDK has not yet bootstrapped.
  Future<String?> readCourierId() async {
    if (_sdk == null) return null;
    try {
      return await _sdk!.getAppsFlyerUID();
    } catch (_) {
      return null;
    }
  }

  /// Build the POST body for the realm endpoint.
  /// Attribution + deep-link fields are forwarded as-is; device
  /// fields are appended and always overwrite duplicates.
  Future<Map<String, dynamic>> buildRealmPayload({
    required String locale,
    String? pushToken,
  }) async {
    final body = <String, dynamic>{};
    if (_installPayload != null) body.addAll(_installPayload!);
    _deepLinkPayload?.forEach((k, v) => body.putIfAbsent(k, () => v));
    _openPayload?.forEach((k, v) => body.putIfAbsent(k, () => v));

    final uid = await readCourierId();
    body['af_id'] = uid ?? '';
    body['bundle_id'] = OlympConfig.mortalBundle;
    body['os'] = Platform.isAndroid ? 'Android' : 'iOS';
    body['store_id'] = OlympConfig.mortalStoreId;
    body['locale'] = locale;

    if (pushToken != null && pushToken.isNotEmpty) {
      body['push_token'] = pushToken;
    }
    if (OlympConfig.sanctumProjectNumber.isNotEmpty) {
      body['firebase_project_id'] = OlympConfig.sanctumProjectNumber;
    }

    if (kDebugMode) {
      debugPrint('[Courier] Realm body: ${jsonEncode(body)}');
    }
    return body;
  }
}
