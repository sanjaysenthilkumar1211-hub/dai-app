import 'package:flutter/foundation.dart';

import '../../data/models/behavioral_snapshot.dart';
import '../../domain/repository/behavior_repository.dart';

/// State holder for the Insights (analytics / history) screen.
class InsightsProvider extends ChangeNotifier {
  final BehaviorRepository _repository;

  InsightsProvider({required BehaviorRepository repository})
      : _repository = repository;

  List<BehavioralSnapshot> _weeklyHistory = [];
  List<BehavioralSnapshot> _dailyHistory = [];
  String _peakRiskTime = '--';
  double _weeklyAvgDAI = 0;
  double _weeklyAvgCSI = 0;

  List<BehavioralSnapshot> get weeklyHistory => _weeklyHistory;
  List<BehavioralSnapshot> get dailyHistory => _dailyHistory;
  String get peakRiskTime => _peakRiskTime;
  double get weeklyAvgDAI => _weeklyAvgDAI;
  double get weeklyAvgCSI => _weeklyAvgCSI;

  Future<void> loadInsights() async {
    _weeklyHistory =
        _repository.getHistory(within: const Duration(days: 7));
    _dailyHistory =
        _repository.getHistory(within: const Duration(hours: 24));

    if (_weeklyHistory.isNotEmpty) {
      _weeklyAvgDAI = _weeklyHistory
              .map((s) => s.daiScore)
              .reduce((a, b) => a + b) /
          _weeklyHistory.length;
      _weeklyAvgCSI = _weeklyHistory
              .map((s) => s.cognitiveStrainIndex)
              .reduce((a, b) => a + b) /
          _weeklyHistory.length;

      // Peak risk hour
      final hourScores = <int, List<double>>{};
      for (final s in _weeklyHistory) {
        hourScores.putIfAbsent(s.timestamp.hour, () => []).add(s.daiScore);
      }

      int peakHour = 0;
      double peakAvg = 0;
      hourScores.forEach((hour, scores) {
        final avg = scores.reduce((a, b) => a + b) / scores.length;
        if (avg > peakAvg) {
          peakAvg = avg;
          peakHour = hour;
        }
      });
      _peakRiskTime = '${peakHour.toString().padLeft(2, '0')}:00';
    }

    notifyListeners();
  }
}
