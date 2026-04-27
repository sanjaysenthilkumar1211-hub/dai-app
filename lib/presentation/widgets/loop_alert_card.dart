import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/engines/loop_detection_engine.dart';

/// Card showing detected compulsive app‑switching loops.
class LoopAlertCard extends StatelessWidget {
  final List<LoopPattern> loops;
  final double loopScore;

  const LoopAlertCard({
    super.key,
    required this.loops,
    required this.loopScore,
  });

  @override
  Widget build(BuildContext context) {
    if (loops.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            const Text('✅', style: TextStyle(fontSize: 24)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('No Repetitive Switching',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(color: DAITheme.success)),
                  const Text('You\'re using apps normally — no repetitive patterns detected!',
                      style: TextStyle(
                          color: DAITheme.textSecondary, fontSize: 12)),
                ],
              ),
            ),
          ]),
        ),
      );
    }

    final severity = loopScore > 0.6
        ? DAITheme.danger
        : loopScore > 0.3
            ? DAITheme.warning
            : DAITheme.secondary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Text('🔄', style: TextStyle(fontSize: 24)),
              const SizedBox(width: 8),
              Text('Repetitive App Switching',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: DAITheme.textPrimary)),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: severity.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${(loopScore * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                      color: severity,
                      fontWeight: FontWeight.bold,
                      fontSize: 12),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            ...loops.take(3).map((loop) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [
                    Icon(Icons.warning_amber_rounded,
                        size: 16, color: severity),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(loop.description,
                          style: const TextStyle(
                              color: DAITheme.textSecondary, fontSize: 13),
                          overflow: TextOverflow.ellipsis),
                    ),
                  ]),
                )),
          ],
        ),
      ),
    );
  }
}
