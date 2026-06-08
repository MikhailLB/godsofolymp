import 'envoy_endpoint.dart';
import 'herald_keys.dart';
import 'mortal_links.dart';

// ============================================================
// OLYMP CONFIG - single facade for all gray-flow constants
// ============================================================
// Replaces the upstream `AppSettings`. Naming, layout and lookup
// helpers are deliberately different so two builds based on the
// same template do not share identical symbol tables.
// ============================================================

class OlympConfig {
  OlympConfig._();

  /// Android applicationId / Play Store package id.
  static const String mortalBundle = 'com.kozkigames.godsofolymp';

  /// Same as the bundle on Android; left distinct for iOS parity.
  static const String mortalStoreId = 'com.kozkigames.godsofolymp';

  /// User-visible app name; used in foreground notification titles.
  static const String mortalLabel = 'Gods of Olymp';

  /// iOS App Store numeric id (Android builds leave this empty).
  static const String iosStoreId = '';

  /// POST URL for the realm decision endpoint.
  static String get realmEndpoint => resolveEnvoyUrl();

  /// AppsFlyer Dev Key (decoded at call site).
  static String get heraldDevKey => resolveHeraldKey();

  /// Firebase project number (decoded at call site).
  static String get sanctumProjectNumber => resolveSanctumProject();

  /// Public-facing legal links surfaced by the mortal realm.
  static String get privacyUrl => mortalPrivacyUrl;
  static String get supportUrl => mortalSupportUrl;

  /// Cooldown (seconds) before the herald permission gate
  /// re-shows when the user dismisses it with Skip.
  static const int heraldSkipCooldown = 3 * 24 * 60 * 60; // 3 days.

  /// Delay between the first AppsFlyer Organic callback and the
  /// fallback GCD retry call (AppsFlyer SDK false-organic fix).
  static const int courierRetryDelay = 5;
}
