import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models/digital_personality.dart';

/// Shows the user's digital personality badge with trait bars.
class PersonalityBadge extends StatelessWidget {
  final DigitalPersonality personality;

  const PersonalityBadge({super.key, required this.personality});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Text(personality.emoji, style: const TextStyle(fontSize: 48)),
          const SizedBox(height: 8),
          Text(
            personality.label,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: DAITheme.primary, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            personality.description,
            textAlign: TextAlign.center,
            style:
                const TextStyle(color: DAITheme.textSecondary, fontSize: 13),
          ),
          if (personality.traits.isNotEmpty) ...[
            const SizedBox(height: 16),
            ...personality.traits.entries.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [
                    Expanded(
                      flex: 2,
                      child: Text(e.key,
                          style: const TextStyle(
                              color: DAITheme.textSecondary, fontSize: 12)),
                    ),
                    Expanded(
                      flex: 3,
                      child: LinearProgressIndicator(
                        value: e.value.clamp(0.0, 1.0),
                        backgroundColor:
                            DAITheme.primary.withValues(alpha: 0.1),
                        valueColor:
                            const AlwaysStoppedAnimation(DAITheme.primary),
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 35,
                      child: Text(
                        '${(e.value * 100).toStringAsFixed(0)}%',
                        style: const TextStyle(
                            color: DAITheme.textSecondary, fontSize: 11),
                      ),
                    ),
                  ]),
                )),
          ],
        ]),
      ),
    );
  }
}
