import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'archives_keeper.dart';
import 'mortal_http_envoy.dart';

// ============================================================
// HERALD RELAY - Firebase Messaging + local notifications
// ============================================================
// Owns push token rotation, foreground notification rendering
// (Android only, iOS has system banners) and the three URL-from-
// notification routing modes:
//
//   * Cold start (app killed)        -> save URL via the keeper
//                                       so the gateway can use it
//                                       on its very first frame.
//   * Warm background tap            -> deliver via `onCarriedUrl`
//                                       to the WebView live; do
//                                       NOT persist (one-shot).
//   * Foreground notification + tap  -> deliver via `onCarriedUrl`.
//
// Permission tracking:
//   When the system dialog returns `denied` we set the keeper's
//   OS-block flag because Android will not show that dialog again
//   for the lifetime of this install.
// ============================================================

@pragma('vm:entry-point')
Future<void> _olympBackgroundMessenger(RemoteMessage message) async {
  // Intentionally empty - the OS renders the notification and the
  // tap is handled when the app resumes / cold-starts.
}

class HeraldRelay {
  static const String _channelId = 'olymp_high_importance';
  static const String _channelTitle = 'Olymp Push';
  static const String _notificationIcon = '@drawable/ic_notification';

  final ArchivesKeeper _keeper;
  final FlutterLocalNotificationsPlugin _localPlugin =
      FlutterLocalNotificationsPlugin();

  FirebaseMessaging? _fcm;
  String? _token;
  bool _ready = false;

  /// Invoked when a notification with a URL arrives while the app
  /// is warm (background tap, or foreground tap). The veil screen
  /// listens here to live-navigate.
  void Function(String url)? onCarriedUrl;

  /// Invoked when FCM rotates the token. The gateway re-POSTs to
  /// the realm endpoint with the new value.
  void Function(String token)? onTokenRotated;

  HeraldRelay(this._keeper);

  String? get courierToken => _token;

  Future<void> ignite() async {
    if (_ready) return;
    try {
      await Firebase.initializeApp();
      _fcm = FirebaseMessaging.instance;

      FirebaseMessaging.onBackgroundMessage(_olympBackgroundMessenger);

      await _wireLocalChannel();

      _token = await _fcm!.getToken();
      _fcm!.onTokenRefresh.listen((fresh) {
        _token = fresh;
        onTokenRotated?.call(fresh);
      });

      FirebaseMessaging.onMessage.listen(_renderForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(_onWarmTap);

      final initial = await _fcm!.getInitialMessage();
      if (initial != null) _onColdTap(initial);

      _ready = true;
    } catch (_) {
      // Firebase missing - keep app usable without push.
    }
  }

  Future<void> _wireLocalChannel() async {
    const androidInit = AndroidInitializationSettings(_notificationIcon);
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _localPlugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: (response) {
        if (response.payload == null) return;
        try {
          final data =
              jsonDecode(response.payload!) as Map<String, dynamic>;
          final url = data['url'] as String?;
          if (url != null && url.isNotEmpty) onCarriedUrl?.call(url);
        } catch (_) {}
      },
    );

    if (Platform.isAndroid) {
      final android = _localPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelTitle,
          description: 'Channel for Olymp push notifications',
          importance: Importance.high,
        ),
      );
    }
  }

  /// Ask the OS for notification permission. Returns true when
  /// the user accepted. Persists the OS-block flag on denial so
  /// the herald gate never reappears for nothing.
  Future<bool> petitionPermission() async {
    if (_fcm == null) return false;
    final settings = await _fcm!.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    final accepted =
        settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional;
    await _keeper.markHeraldGranted(accepted);
    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      await _keeper.markHeraldOsBlocked();
    }
    return accepted;
  }

  void _renderForeground(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    if (!Platform.isAndroid) return; // iOS handles its own banners.

    AndroidNotificationDetails details;
    final pictureUrl = notification.android?.imageUrl;
    if (pictureUrl != null && pictureUrl.isNotEmpty) {
      final bytes = await _grabImage(pictureUrl);
      if (bytes != null) {
        details = AndroidNotificationDetails(
          _channelId,
          _channelTitle,
          importance: Importance.high,
          priority: Priority.high,
          icon: _notificationIcon,
          styleInformation: BigPictureStyleInformation(
            ByteArrayAndroidBitmap(bytes),
            largeIcon:
                const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          ),
        );
      } else {
        details = const AndroidNotificationDetails(
          _channelId,
          _channelTitle,
          importance: Importance.high,
          priority: Priority.high,
          icon: _notificationIcon,
        );
      }
    } else {
      details = const AndroidNotificationDetails(
        _channelId,
        _channelTitle,
        importance: Importance.high,
        priority: Priority.high,
        icon: _notificationIcon,
      );
    }

    final payload =
        message.data.isNotEmpty ? jsonEncode(message.data) : null;

    await _localPlugin.show(
      notification.hashCode,
      notification.title,
      notification.body,
      NotificationDetails(android: details),
      payload: payload,
    );
  }

  void _onColdTap(RemoteMessage message) {
    final url = message.data['url'] as String?;
    if (url != null && url.isNotEmpty) {
      _keeper.deliverPushUrl(url);
    }
  }

  void _onWarmTap(RemoteMessage message) {
    final url = message.data['url'] as String?;
    if (url != null && url.isNotEmpty) onCarriedUrl?.call(url);
  }

  Future<Uint8List?> _grabImage(String url) async {
    try {
      final resp = await mortalEnvoy
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) return resp.bodyBytes;
    } catch (_) {}
    return null;
  }
}
