import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game/data.dart';

/// Saved progress: manna in the bank, best score, who you have unlocked.
class Store extends ChangeNotifier {
  Store._();
  static final Store i = Store._();

  SharedPreferences? _p;
  int best = 0;
  int manna = 0;
  int runs = 0;
  int farthest = 0;
  Set<String> unlocked = {'adam'};
  String selected = 'adam';
  bool sound = true;
  bool music = true;
  bool onboarded = false;

  static const devManna = int.fromEnvironment('DEV_MANNA');
  static const devUnlock = String.fromEnvironment('DEV_UNLOCK');
  static const devRunner = String.fromEnvironment('RUNNER');

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    final p = _p!;
    best = p.getInt('best') ?? 0;
    manna = p.getInt('manna') ?? 0;
    runs = p.getInt('runs') ?? 0;
    farthest = p.getInt('farthest') ?? 0;
    unlocked = {
      ...(p.getStringList('unlocked') ?? const ['adam']),
      'adam',
    };
    selected = p.getString('selected') ?? 'adam';
    sound = p.getBool('sound') ?? true;
    music = p.getBool('music') ?? true;
    // Players from before onboarding existed have already run, so skip it for them.
    onboarded = p.getBool('onboarded') ?? (p.getInt('runs') ?? 0) > 0;
    if (devManna > 0) manna = devManna;
    if (devUnlock.isNotEmpty) unlocked.addAll(devUnlock == 'all' ? runners.map((r) => r.id) : devUnlock.split(','));
    if (devRunner.isNotEmpty) {
      selected = devRunner;
      unlocked.add(devRunner);
    }
    if (!unlocked.contains(selected)) selected = 'adam';
  }

  Runner get runner => runnerById(selected);
  bool has(String id) => unlocked.contains(id);

  void select(String id) {
    if (!has(id)) return;
    selected = id;
    _save();
  }

  bool unlock(Runner r) {
    if (has(r.id) || manna < r.cost) return false;
    manna -= r.cost;
    unlocked.add(r.id);
    selected = r.id;
    _save();
    return true;
  }

  /// Bank what a run earned. Returns true for a new best.
  bool endRun({required int score, required int earned, required int distance}) {
    runs++;
    manna += earned;
    if (distance > farthest) farthest = distance;
    final record = score > best;
    if (record) best = score;
    _save();
    return record;
  }

  void finishOnboarding() {
    if (onboarded) return;
    onboarded = true;
    _save();
  }

  void toggleSound() {
    sound = !sound;
    _save();
  }

  void toggleMusic() {
    music = !music;
    _save();
  }

  void spend(int n) {
    manna = (manna - n).clamp(0, 1 << 31);
    _save();
  }

  void _save() {
    notifyListeners();
    final p = _p;
    if (p == null) return;
    p.setInt('best', best);
    p.setInt('manna', manna);
    p.setInt('runs', runs);
    p.setInt('farthest', farthest);
    p.setStringList('unlocked', unlocked.toList());
    p.setString('selected', selected);
    p.setBool('sound', sound);
    p.setBool('music', music);
    p.setBool('onboarded', onboarded);
  }
}
