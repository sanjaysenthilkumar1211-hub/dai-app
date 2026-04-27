import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/models/emotion_entry.dart';
import '../providers/emotion_provider.dart';

/// Emotion-mapping widget: quick mood check-in + per-app correlations.
class EmotionMappingCard extends StatefulWidget {
  const EmotionMappingCard({super.key});

  @override
  State<EmotionMappingCard> createState() => _EmotionMappingCardState();
}

class _EmotionMappingCardState extends State<EmotionMappingCard> {
  int _moodBefore = 3;
  int _moodAfter = 3;
  String _selectedApp = '';
  bool _showForm = false;

  static const _moods = ['😞', '😕', '😐', '🙂', '😊'];

  @override
  Widget build(BuildContext context) {
    return Consumer<EmotionProvider>(
      builder: (_, prov, __) {
        final correlations = prov.correlations;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(children: [
                  const Text('🧠', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 8),
                  Text('Emotion Mapping',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(color: DAITheme.textPrimary)),
                  const Spacer(),
                  IconButton(
                    icon: Icon(
                        _showForm ? Icons.close : Icons.add_reaction_outlined,
                        color: DAITheme.primary,
                        size: 20),
                    onPressed: () => setState(() => _showForm = !_showForm),
                  ),
                ]),

                // Check-in form
                if (_showForm) ...[
                  const Divider(),
                  _moodRow('Before using app:', _moodBefore,
                      (v) => setState(() => _moodBefore = v)),
                  const SizedBox(height: 8),
                  _moodRow('After using app:', _moodAfter,
                      (v) => setState(() => _moodAfter = v)),
                  const SizedBox(height: 8),
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'App name (e.g. Instagram)',
                      hintStyle: const TextStyle(
                          color: DAITheme.textSecondary, fontSize: 13),
                      filled: true,
                      fillColor: DAITheme.cardColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                    style: const TextStyle(fontSize: 13),
                    onChanged: (v) => _selectedApp = v.trim(),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DAITheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      onPressed: () {
                        if (_selectedApp.isEmpty) return;
                        final entry = EmotionEntry(
                          timestamp: DateTime.now(),
                          packageName:
                              _selectedApp.toLowerCase().replaceAll(' ', '.'),
                          appName: _selectedApp,
                          moodBefore: _moodBefore,
                          moodAfter: _moodAfter,
                          sessionDurationSeconds: 0,
                        );
                        prov.addEmotionEntry(entry);
                        setState(() {
                          _showForm = false;
                          _moodBefore = 3;
                          _moodAfter = 3;
                          _selectedApp = '';
                        });
                      },
                      child: const Text('Log Mood',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],

                // Correlations
                if (correlations.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('App-Mood Correlations',
                      style: TextStyle(
                          color: DAITheme.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ...correlations.take(5).map(_correlationRow),
                ],

                if (correlations.isEmpty && !_showForm)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                        'Tap + to log your mood before & after using an app.',
                        style: TextStyle(
                            color: DAITheme.textSecondary.withValues(alpha: 0.7),
                            fontSize: 12)),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _moodRow(String label, int value, ValueChanged<int> onChanged) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(label,
              style: const TextStyle(
                  color: DAITheme.textSecondary, fontSize: 12)),
        ),
        ...List.generate(5, (i) {
          final idx = i + 1;
          return GestureDetector(
            onTap: () => onChanged(idx),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: idx == value
                    ? DAITheme.primary.withValues(alpha: 0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(_moods[i], style: const TextStyle(fontSize: 20)),
            ),
          );
        }),
      ],
    );
  }

  Widget _correlationRow(AppEmotionCorrelation c) {
    final delta = c.avgMoodAfter - c.avgMoodBefore;
    final color = delta > 0
        ? DAITheme.success
        : delta < 0
            ? DAITheme.danger
            : DAITheme.textSecondary;
    final arrow = delta > 0
        ? '↑'
        : delta < 0
            ? '↓'
            : '→';

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        Expanded(
          child: Text(c.appName,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        ),
        Text('${c.impactLabel} $arrow',
            style:
                TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
        const SizedBox(width: 8),
        Text('(${c.totalCheckins} logs)',
            style: const TextStyle(
                color: DAITheme.textSecondary, fontSize: 10)),
      ]),
    );
  }
}
