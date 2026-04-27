import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/engines/intervention_engine.dart';

/// Visual card for an active behavioural intervention recommendation.
class InterventionCard extends StatelessWidget {
  final Intervention intervention;

  const InterventionCard({super.key, required this.intervention});

  @override
  Widget build(BuildContext context) {
    final color = _levelColor(intervention.level);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(_levelIcon(intervention.level), color: color, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(intervention.title,
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
              ),
            ]),
            const SizedBox(height: 8),
            Text(intervention.message,
                style: const TextStyle(
                    color: DAITheme.textPrimary, fontSize: 14)),
            if (intervention.suggestion != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('💡', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(intervention.suggestion!,
                          style: TextStyle(color: color, fontSize: 13)),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _levelColor(InterventionLevel level) {
    switch (level) {
      case InterventionLevel.urgent:
        return DAITheme.danger;
      case InterventionLevel.moderate:
        return DAITheme.warning;
      case InterventionLevel.gentle:
        return DAITheme.secondary;
      case InterventionLevel.none:
        return DAITheme.success;
    }
  }

  IconData _levelIcon(InterventionLevel level) {
    switch (level) {
      case InterventionLevel.urgent:
        return Icons.error;
      case InterventionLevel.moderate:
        return Icons.warning;
      case InterventionLevel.gentle:
        return Icons.info;
      case InterventionLevel.none:
        return Icons.check_circle;
    }
  }
}
