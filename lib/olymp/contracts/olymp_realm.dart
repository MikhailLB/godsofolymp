/// Realm decision persisted across launches.
///
/// `veiled`       - the gateway has never resolved a realm yet
/// `mortalWorld`  - user is paid traffic; gray oracle veil is shown
/// `divineWorld`  - user is organic; the native arcade game is shown
enum OlympRealm {
  veiled,
  mortalWorld,
  divineWorld;

  static OlympRealm fromMark(String? mark) {
    switch (mark) {
      case 'mortal':
        return OlympRealm.mortalWorld;
      case 'divine':
        return OlympRealm.divineWorld;
      default:
        return OlympRealm.veiled;
    }
  }

  String get mark {
    switch (this) {
      case OlympRealm.mortalWorld:
        return 'mortal';
      case OlympRealm.divineWorld:
        return 'divine';
      case OlympRealm.veiled:
        return 'veiled';
    }
  }
}
