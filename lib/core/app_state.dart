import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gods.dart';

/// Persistent player profile and settings, shared app-wide.
class AppState extends ChangeNotifier {
  AppState._();
  static final AppState instance = AppState._();

  late SharedPreferences _prefs;

  int coins = 0;
  int highScore = 0;
  int gamesPlayed = 0;
  int totalGemsSmashed = 0;
  int bestCombo = 0;
  String selectedGodId = 'zeus';
  Set<String> unlockedGods = {'zeus'};
  bool soundOn = true;
  bool musicOn = true;
  bool tutorialSeen = false;

  GodData get selectedGod => Gods.byId(selectedGodId);

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    coins = _prefs.getInt('coins') ?? 0;
    highScore = _prefs.getInt('highScore') ?? 0;
    gamesPlayed = _prefs.getInt('gamesPlayed') ?? 0;
    totalGemsSmashed = _prefs.getInt('totalGemsSmashed') ?? 0;
    bestCombo = _prefs.getInt('bestCombo') ?? 0;
    selectedGodId = _prefs.getString('selectedGodId') ?? 'zeus';
    unlockedGods = (_prefs.getStringList('unlockedGods') ?? ['zeus']).toSet();
    unlockedGods.add('zeus');
    soundOn = _prefs.getBool('soundOn') ?? true;
    musicOn = _prefs.getBool('musicOn') ?? true;
    tutorialSeen = _prefs.getBool('tutorialSeen') ?? false;
    notifyListeners();
  }

  bool isUnlocked(String id) => unlockedGods.contains(id);

  bool canAfford(int cost) => coins >= cost;

  /// Returns true if the purchase succeeded.
  bool buyGod(GodData god) {
    if (isUnlocked(god.id)) return true;
    if (coins < god.cost) return false;
    coins -= god.cost;
    unlockedGods.add(god.id);
    _prefs.setInt('coins', coins);
    _prefs.setStringList('unlockedGods', unlockedGods.toList());
    notifyListeners();
    return true;
  }

  void selectGod(String id) {
    if (!isUnlocked(id)) return;
    selectedGodId = id;
    _prefs.setString('selectedGodId', id);
    notifyListeners();
  }

  /// Commit results at the end of a run.
  void recordRun({
    required int score,
    required int coinsEarned,
    required int gemsSmashed,
    required int combo,
  }) {
    coins += coinsEarned;
    gamesPlayed += 1;
    totalGemsSmashed += gemsSmashed;
    if (score > highScore) highScore = score;
    if (combo > bestCombo) bestCombo = combo;
    _prefs.setInt('coins', coins);
    _prefs.setInt('gamesPlayed', gamesPlayed);
    _prefs.setInt('totalGemsSmashed', totalGemsSmashed);
    _prefs.setInt('highScore', highScore);
    _prefs.setInt('bestCombo', bestCombo);
    notifyListeners();
  }

  void addCoins(int amount) {
    coins += amount;
    _prefs.setInt('coins', coins);
    notifyListeners();
  }

  void setSound(bool v) {
    soundOn = v;
    _prefs.setBool('soundOn', v);
    notifyListeners();
  }

  void setMusic(bool v) {
    musicOn = v;
    _prefs.setBool('musicOn', v);
    notifyListeners();
  }

  void markTutorialSeen() {
    tutorialSeen = true;
    _prefs.setBool('tutorialSeen', true);
    notifyListeners();
  }

  Future<void> resetProgress() async {
    coins = 0;
    highScore = 0;
    gamesPlayed = 0;
    totalGemsSmashed = 0;
    bestCombo = 0;
    selectedGodId = 'zeus';
    unlockedGods = {'zeus'};
    await _prefs.remove('coins');
    await _prefs.remove('highScore');
    await _prefs.remove('gamesPlayed');
    await _prefs.remove('totalGemsSmashed');
    await _prefs.remove('bestCombo');
    await _prefs.setString('selectedGodId', 'zeus');
    await _prefs.setStringList('unlockedGods', ['zeus']);
    notifyListeners();
  }
}
