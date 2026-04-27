import 'package:flutter/foundation.dart';

import '../data/local/hive_storage.dart';
import '../avatar/avatar_state.dart';
import '../avatar/brain_load_state.dart';
import '../avatar/emotion_state.dart';
import '../avatar/fusion_engine.dart';

/// Reactive provider that holds the current [EmotionState],
/// computes the fused [AvatarState], and persists emotion to Hive.
class AvatarProvider extends ChangeNotifier {
  final HiveStorage _storage;

  AvatarProvider({required HiveStorage storage}) : _storage = storage {
    _loadPersistedEmotion();
  }

  // ── State ─────────────────────────────────────────────────────
  EmotionState _emotion = EmotionState.neutral;
  BrainLoadState _brainLoad = BrainLoadState.calm;
  AvatarState _avatarState = AvatarState.calmNeutral;

  double _daiScore = 0;
  double _strainIndex = 0;
  double _fusionScore = 0;

  // ── Getters ───────────────────────────────────────────────────
  EmotionState get emotion => _emotion;
  BrainLoadState get brainLoad => _brainLoad;
  AvatarState get avatarState => _avatarState;
  double get daiScore => _daiScore;
  double get strainIndex => _strainIndex;
  double get fusionScore => _fusionScore;

  // ── Emotion Selection (user tap) ──────────────────────────────

  void setEmotion(EmotionState newEmotion) {
    if (_emotion == newEmotion) return;
    _emotion = newEmotion;
    _persistEmotion();
    _recompute();
  }

  // ── DAI / Strain Update (called after engine refresh) ─────────

  void updateFromEngines({
    required double daiScore,
    double strainIndex = 0,
  }) {
    _daiScore = daiScore;
    _strainIndex = strainIndex;
    _brainLoad = FusionEngine.classifyLoad(daiScore, strainIndex);
    _recompute();
  }

  // ── Internal ──────────────────────────────────────────────────

  void _recompute() {
    _fusionScore = FusionEngine.fusionScore(
      daiScore: _daiScore,
      strainIndex: _strainIndex,
      emotion: _emotion,
    );
    _avatarState = FusionEngine.fuse(
      daiScore: _daiScore,
      strainIndex: _strainIndex,
      emotion: _emotion,
    );
    notifyListeners();
  }

  void _persistEmotion() {
    _storage.saveSetting('avatar_emotion', _emotion.name);
  }

  void _loadPersistedEmotion() {
    final stored = _storage.getSetting('avatar_emotion') as String?;
    _emotion = EmotionState.fromString(stored);
  }
}
