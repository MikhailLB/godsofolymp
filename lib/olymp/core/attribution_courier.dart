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
// Owns the AppsFlyer SDK lifecycle, captures the three flavours
// of attribution data (install conversion, app-open attribution,
// deep link), and assembles the JSON body posted to the realm
// decision endpoint.
//
// ⚠️  PLATFORM-CHANNEL MAP TYPING
// The Flutter plugin (appsflyer_sdk 6.18) delivers the conversion
// payload through a MethodChannel that yields
// `Map<dynamic, dynamic>` (because `jsonDecode` is used inside
// the plugin). A naive `data is Map<String, dynamic>` check FAILS
// silently because Dart Map generics are invariant. That bug
// would make the body we POST to the realm endpoint lose all
// attribution fields (af_status, media_source, campaign, ...)
// and look organic to every back-end.
//
// All map-shaped values coming from AppsFlyer therefore go through
// `_normaliseMap` which deep-converts `Map<dynamic, dynamic>` to
// `Map<String, dynamic>`.
// ============================================================

class AttributionCourier {
  AppsflyerSdk? _sdk;

  Map<String, dynamic>? _installPayload;
  Map<String, dynamic>? _deepLinkPayload;
  Map<String, dynamic>? _openPayload;

  final Completer<Map<String, dynamic>> _installSignal = Completer();
  final Completer<void> _deepLinkSignal = Completer();

  bool _started = false;

  /// Deep-converts an arbitrarily typed map (typically
  /// `Map<dynamic, dynamic>`) into a `Map<String, dynamic>` while
  /// also normalising nested maps and lists. Returns null if the
  /// input is not map-shaped.
  static Map<String, dynamic>? _normaliseMap(Object? raw) {
    if (raw is Map) {
      final out = <String, dynamic>{};
      raw.forEach((k, v) {
        final key = k?.toString();
        if (key == null) return;
        out[key] = _normaliseValue(v);
      });
      return out;
    }
    return null;
  }

  static Object? _normaliseValue(Object? v) {
    if (v is Map) return _normaliseMap(v);
    if (v is List) return v.map(_normaliseValue).toList();
    return v;
  }

  Future<void> launch() async {
    if (_started) return;
    _started = true;

    final options = AppsFlyerOptions(
      afDevKey: OlympConfig.heraldDevKey,
      appId: OlympConfig.iosStoreId,
      showDebug: kDebugMode,
      timeToWaitForATTUserAuthorization: 10,
    );

    if (kDebugMode) {
      debugPrint('[Courier] launch dev_key='
          '${OlympConfig.heraldDevKey.isEmpty ? "<empty>" : "<set>"} '
          'bundle=${OlympConfig.mortalBundle}');
    }

    _sdk = AppsflyerSdk(options);

    _sdk!.onInstallConversionData((rawData) async {
      if (kDebugMode) {
        debugPrint('[Courier] onInstallConversionData raw: $rawData');
        debugPrint('[Courier] onInstallConversionData runtimeType: '
            '${rawData?.runtimeType}');
      }

      final wrapper = _normaliseMap(rawData) ?? <String, dynamic>{};
      var payload = _normaliseMap(wrapper['payload']) ?? wrapper;

      if (kDebugMode) {
        debugPrint('[Courier] install payload keys: ${payload.keys.toList()}');
        debugPrint('[Courier] install af_status=${payload['af_status']} '
            'media_source=${payload['media_source']} '
            'campaign=${payload['campaign']} '
            'is_first_launch=${payload['is_first_launch']}');
      }

      if (payload['af_status'] == 'Organic') {
        if (kDebugMode) {
          debugPrint('[Courier] organic on first cb -> waiting '
              '${OlympConfig.courierRetryDelay}s then GCD retry');
        }
        await Future<void>.delayed(
            Duration(seconds: OlympConfig.courierRetryDelay));
        final fresh = await _replayConversion();
        if (fresh != null) {
          if (kDebugMode) {
            debugPrint('[Courier] GCD retry payload keys: '
                '${fresh.keys.toList()}');
            debugPrint('[Courier] GCD af_status=${fresh['af_status']} '
                'media_source=${fresh['media_source']}');
          }
          payload = fresh;
        } else if (kDebugMode) {
          debugPrint('[Courier] GCD retry returned null - keeping Organic');
        }
      }

      _installPayload = payload;
      if (!_installSignal.isCompleted) {
        _installSignal.complete(payload);
      }
    });

    _sdk!.onAppOpenAttribution((rawData) {
      if (kDebugMode) {
        debugPrint('[Courier] onAppOpenAttribution raw: $rawData');
      }
      final wrapper = _normaliseMap(rawData) ?? <String, dynamic>{};
      final payload = _normaliseMap(wrapper['payload']) ?? wrapper;
      _openPayload = payload;
      if (kDebugMode) {
        debugPrint('[Courier] app-open payload keys: ${payload.keys.toList()}');
      }
    });

    _sdk!.onDeepLinking((result) {
      if (kDebugMode) {
        debugPrint('[Courier] onDeepLinking status=${result.status} '
            'error=${result.error}');
      }
      try {
        final link = result.deepLink;
        if (link != null) {
          final ce = _normaliseMap(link.clickEvent);
          if (ce != null && ce.isNotEmpty) {
            _deepLinkPayload = ce;
            if (kDebugMode) {
              debugPrint('[Courier] deepLink clickEvent keys: '
                  '${ce.keys.toList()}');
              debugPrint('[Courier] deepLink af_status=${ce['af_status']} '
                  'media_source=${ce['media_source']} '
                  'campaign=${ce['campaign']} '
                  'deep_link_value=${ce['deep_link_value']}');
            }
          }
        }
      } catch (e) {
        if (kDebugMode) debugPrint('[Courier] deepLink parse failed: $e');
      }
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
      if (kDebugMode) debugPrint('[Courier] initSdk completed');
    } catch (e) {
      if (kDebugMode) debugPrint('[Courier] initSdk failed: $e');
    }
  }

  /// GCD fallback - second chance to fetch real attribution after
  /// a false-organic first callback.
  Future<Map<String, dynamic>?> _replayConversion() async {
    try {
      final uid = await readCourierId();
      if (uid == null || uid.isEmpty) {
        if (kDebugMode) debugPrint('[Courier] GCD: courier id missing');
        return null;
      }
      final appId = Platform.isIOS
          ? OlympConfig.iosStoreId
          : OlympConfig.mortalBundle;
      final url = resolveCourierFallbackUrl(appId, uid);
      if (url.isEmpty) {
        if (kDebugMode) debugPrint('[Courier] GCD: fallback URL empty');
        return null;
      }
      if (kDebugMode) debugPrint('[Courier] GCD GET $url');

      final resp = await mortalEnvoy.get(
        Uri.parse(url),
        headers: {
          'authorization': 'Bearer ${OlympConfig.heraldDevKey}',
        },
      ).timeout(const Duration(seconds: 10));

      if (kDebugMode) {
        debugPrint('[Courier] GCD HTTP ${resp.statusCode}');
        final preview = resp.body.length > 400
            ? '${resp.body.substring(0, 400)}...'
            : resp.body;
        debugPrint('[Courier] GCD body: $preview');
      }

      if (resp.statusCode != 200) return null;
      return _normaliseMap(jsonDecode(resp.body));
    } catch (e) {
      if (kDebugMode) debugPrint('[Courier] GCD failed: $e');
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
      onTimeout: () {
        if (kDebugMode) {
          debugPrint('[Courier] install signal TIMED OUT after '
              '${hardTimeout.inSeconds}s - proceeding with empty payload');
        }
        return <String, dynamic>{};
      },
    );
  }

  Future<void> awaitDeepLinkSignal({
    Duration hardTimeout = const Duration(seconds: 5),
  }) async {
    await _deepLinkSignal.future.timeout(hardTimeout, onTimeout: () {
      if (kDebugMode) {
        debugPrint('[Courier] deep-link signal timed out after '
            '${hardTimeout.inSeconds}s');
      }
    });
  }

  /// AppsFlyer install UID (`getAppsFlyerUID`).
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
      debugPrint('[Courier] -------- realm payload --------');
      debugPrint('[Courier]   af_status      = ${body['af_status']}');
      debugPrint('[Courier]   media_source   = ${body['media_source']}');
      debugPrint('[Courier]   campaign       = ${body['campaign']}');
      debugPrint('[Courier]   is_first_launch= ${body['is_first_launch']}');
      debugPrint('[Courier]   af_id          = ${body['af_id']}');
      debugPrint('[Courier]   bundle_id      = ${body['bundle_id']}');
      debugPrint('[Courier]   keys           = ${body.keys.toList()}');
      debugPrint('[Courier]   full json      = ${jsonEncode(body)}');
      debugPrint('[Courier] -------------------------------');
    }
    return body;
  }
}
