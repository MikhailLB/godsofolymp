import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../contracts/olymp_realm.dart';

// ============================================================
// ARCHIVES KEEPER - prefs + secure storage facade
// ============================================================
// Wraps the two persistence layers the gray flow needs:
//   * SharedPreferences for non-secret flags (realm, skip ts).
//   * FlutterSecureStorage for URLs (saved veil URL + one-off
//     push URL).
//
// The two storage keys for the herald gate are intentional:
//   - `herald_grant`    : true if the system permission dialog
//                         was answered with Allow.
//   - `herald_os_block` : true if the system dialog was Denied
//                         once - Android will not show it again,
//                         so we must stop pestering the user.
// ============================================================

class ArchivesKeeper {
  static const _kRealm = 'olymp.realm';
  static const _kVeilUrl = 'olymp.veil_url';
  static const _kVeilExpiry = 'olymp.veil_expiry';
  static const _kHeraldSkipUntil = 'olymp.herald_skip_until';
  static const _kHeraldGrant = 'olymp.herald_grant';
  static const _kHeraldOsBlock = 'olymp.herald_os_block';
  static const _kCarriedPushUrl = 'olymp.carried_push_url';

  late SharedPreferences _prefs;
  final FlutterSecureStorage _vault =
      const FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true));

  Future<void> ignite() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ----- Realm decision -----

  OlympRealm currentRealm() {
    return OlympRealm.fromMark(_prefs.getString(_kRealm));
  }

  Future<void> recordRealm(OlympRealm realm) async {
    await _prefs.setString(_kRealm, realm.mark);
  }

  // ----- Saved veil URL (secure) -----

  Future<String?> readVeilUrl() => _vault.read(key: _kVeilUrl);

  Future<void> rememberVeilUrl(String url) =>
      _vault.write(key: _kVeilUrl, value: url);

  // ----- Veil expiry (epoch seconds) -----

  int? veilExpiry() => _prefs.getInt(_kVeilExpiry);

  Future<void> rememberVeilExpiry(int epoch) =>
      _prefs.setInt(_kVeilExpiry, epoch);

  bool isVeilExpired() {
    final at = veilExpiry();
    if (at == null) return true;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return now >= at;
  }

  // ----- Herald permission state -----

  bool isHeraldGranted() => _prefs.getBool(_kHeraldGrant) ?? false;

  Future<void> markHeraldGranted(bool granted) =>
      _prefs.setBool(_kHeraldGrant, granted);

  /// Set once we know the OS has finally said "denied" to the
  /// permission dialog - prevents future shows of the gate even
  /// after the skip cooldown elapses.
  bool isHeraldOsBlocked() => _prefs.getBool(_kHeraldOsBlock) ?? false;

  Future<void> markHeraldOsBlocked() =>
      _prefs.setBool(_kHeraldOsBlock, true);

  int? heraldSkipUntil() => _prefs.getInt(_kHeraldSkipUntil);

  Future<void> rememberHeraldSkip(int epoch) =>
      _prefs.setInt(_kHeraldSkipUntil, epoch);

  bool shouldOfferHeraldGate() {
    if (isHeraldGranted()) return false;
    if (isHeraldOsBlocked()) return false;
    final until = heraldSkipUntil();
    if (until == null) return true;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return now >= until;
  }

  // ----- One-time push URL (secure) -----

  Future<String?> peekCarriedPushUrl() =>
      _vault.read(key: _kCarriedPushUrl);

  Future<void> deliverPushUrl(String? url) async {
    if (url == null) {
      await _vault.delete(key: _kCarriedPushUrl);
    } else {
      await _vault.write(key: _kCarriedPushUrl, value: url);
    }
  }

  Future<String?> drainCarriedPushUrl() async {
    final value = await _vault.read(key: _kCarriedPushUrl);
    if (value != null) {
      await _vault.delete(key: _kCarriedPushUrl);
    }
    return value;
  }
}
