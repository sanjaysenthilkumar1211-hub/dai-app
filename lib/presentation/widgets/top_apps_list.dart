import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models/dai_result.dart';

/// Ranked list of the top‑5 most‑opened apps.
class TopAppsList extends StatelessWidget {
  final List<AppRanking> apps;

  const TopAppsList({super.key, required this.apps});

  @override
  Widget build(BuildContext context) {
    if (apps.isEmpty) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Text('🔥', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Text('Your Most Used Apps',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: DAITheme.textPrimary)),
            ]),
            const SizedBox(height: 12),
            ...apps.asMap().entries.map((entry) {
              final idx = entry.key;
              final app = entry.value;
              final intensity = 1.0 - (idx * 0.15);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: DAITheme.primary
                          .withValues(alpha: intensity * 0.3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${idx + 1}',
                      style: TextStyle(
                        color:
                            DAITheme.primary.withValues(alpha: intensity),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(app.appName,
                        style: const TextStyle(
                            color: DAITheme.textPrimary, fontSize: 14),
                        overflow: TextOverflow.ellipsis),
                  ),
                  Text('opened ${app.openCount} times',
                      style: const TextStyle(
                          color: DAITheme.textSecondary, fontSize: 12)),
                ]),
              );
            }),
          ],
        ),
      ),
    );
  }
}
