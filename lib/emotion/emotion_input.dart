import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../avatar/emotion_state.dart';
import '../../providers/avatar_provider.dart';
import '../../theme/neural_theme.dart';

/// A compact horizontal mood selector (emoji row).
/// Tapping an emoji updates [AvatarProvider.emotion] and persists to Hive.
class EmotionInput extends StatelessWidget {
  const EmotionInput({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AvatarProvider>(
      builder: (context, provider, _) {
        return NeuralTheme.glassCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('🧬', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Text(
                    'How are you feeling?',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: NeuralTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: EmotionState.values.map((emotion) {
                  final isSelected = provider.emotion == emotion;
                  return GestureDetector(
                    onTap: () => provider.setEmotion(emotion),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.15)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                        border: isSelected
                            ? Border.all(
                                color:
                                    NeuralTheme.cyan.withValues(alpha: 0.6),
                                width: 1.5)
                            : null,
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color:
                                      NeuralTheme.cyan.withValues(alpha: 0.25),
                                  blurRadius: 12,
                                  spreadRadius: 1,
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            emotion.emoji,
                            style: TextStyle(
                              fontSize: isSelected ? 28 : 24,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            emotion.label,
                            style: TextStyle(
                              color: isSelected
                                  ? NeuralTheme.textPrimary
                                  : NeuralTheme.textMuted,
                              fontSize: 10,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}
