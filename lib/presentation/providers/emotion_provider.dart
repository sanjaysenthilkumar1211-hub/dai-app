import 'package:flutter/foundation.dart';

import '../../data/models/emotion_entry.dart';
import '../../domain/repository/behavior_repository.dart';

/// State holder for the Emotion Mapping module.
class EmotionProvider extends ChangeNotifier {
  final BehaviorRepository _repository;

  EmotionProvider({required BehaviorRepository repository})
      : _repository = repository;

  List<EmotionEntry> _entries = [];
  List<AppEmotionCorrelation> _correlations = [];

  List<EmotionEntry> get entries => _entries;
  List<AppEmotionCorrelation> get correlations => _correlations;

  Future<void> loadEmotions() async {
    _entries = _repository.getEmotionEntries(
        within: const Duration(days: 30));
    _correlations = _repository.getEmotionCorrelations();
    notifyListeners();
  }

  Future<void> addEmotionEntry(EmotionEntry entry) async {
    await _repository.saveEmotionEntry(entry);
    await loadEmotions();
  }
}
