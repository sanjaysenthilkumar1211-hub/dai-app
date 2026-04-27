/// Digital personality archetypes.
enum PersonalityType { explorer, binger, nightOwl, stressScroller, balanced }

/// Classification result for a user's digital personality.
class DigitalPersonality {
  final PersonalityType type;
  final String label;
  final String description;
  final String emoji;
  final Map<String, double> traits;

  DigitalPersonality({
    required this.type,
    required this.label,
    required this.description,
    required this.emoji,
    required this.traits,
  });

  static const Map<PersonalityType, Map<String, String>> metadata = {
    PersonalityType.explorer: {
      'label': 'Explorer',
      'description': 'You jump between many apps quickly out of curiosity',
      'emoji': '🔍',
    },
    PersonalityType.binger: {
      'label': 'Binger',
      'description': 'You spend long stretches on one app without breaks',
      'emoji': '📺',
    },
    PersonalityType.nightOwl: {
      'label': 'Night Owl',
      'description': 'You use your phone heavily late at night',
      'emoji': '🦉',
    },
    PersonalityType.stressScroller: {
      'label': 'Stress Scroller',
      'description': 'You open and close apps in quick, restless bursts',
      'emoji': '😰',
    },
    PersonalityType.balanced: {
      'label': 'Balanced',
      'description': 'Your phone habits are healthy — great job!',
      'emoji': '⚖️',
    },
  };
}
