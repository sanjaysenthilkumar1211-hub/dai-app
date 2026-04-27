import 'dart:math';

import '../models/cognitive_result.dart';
import '../models/dai_result.dart';
import '../models/digital_personality.dart';
import '../models/prediction_result.dart';
import '../../domain/engines/loop_detection_engine.dart';

/// A single chat message.
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// On-device AI coach chatbot that generates personalised addiction-reduction
/// suggestions based on the user's real usage report data.
class CoachChatService {
  final _random = Random();

  /// Generate a contextual reply to the user's [query] using live report data.
  String generateReply({
    required String query,
    DAIResult? dai,
    CognitiveResult? cognitive,
    PredictionResult? prediction,
    DigitalPersonality? personality,
    List<LoopPattern> loops = const [],
  }) {
    final q = query.toLowerCase().trim();

    // ── Intent detection ─────────────────────────────────────
    if (_matches(q, ['hello', 'hi', 'hey', 'help', 'start'])) {
      return _greetingReply(dai, personality);
    }

    if (_matches(q, ['score', 'addiction', 'dai', 'how bad', 'how am i'])) {
      return _scoreReply(dai);
    }

    if (_matches(q, [
      'brain', 'cognitive', 'strain', 'mental', 'tired', 'fatigue', 'focus'
    ])) {
      return _cognitiveReply(cognitive);
    }

    if (_matches(q, ['loop', 'switch', 'repeat', 'compulsive', 'hopping'])) {
      return _loopReply(loops);
    }

    if (_matches(q, ['predict', 'forecast', 'future', 'trend', 'next'])) {
      return _predictionReply(prediction);
    }

    if (_matches(q, ['personality', 'type', 'style', 'profile'])) {
      return _personalityReply(personality);
    }

    if (_matches(q, ['tip', 'suggest', 'advice', 'reduce', 'improve', 'help me', 'what should', 'what can'])) {
      return _actionableTips(dai, cognitive, personality, loops);
    }

    if (_matches(q, ['sleep', 'night', 'bedtime', 'late'])) {
      return _sleepAdvice(cognitive, personality);
    }

    if (_matches(q, ['app', 'which app', 'top app', 'most used', 'worst app'])) {
      return _appAdvice(dai);
    }

    if (_matches(q, ['break', 'pause', 'rest', 'detox', 'digital detox'])) {
      return _breakAdvice(dai, cognitive);
    }

    if (_matches(q, ['motivat', 'encourage', 'positive', 'good', 'doing well'])) {
      return _motivationalReply(dai);
    }

    if (_matches(q, ['plan', 'schedule', 'routine', 'daily'])) {
      return _dailyPlanReply(dai, cognitive, personality);
    }

    // Fallback: give a general contextual suggestion
    return _contextualFallback(dai, cognitive, prediction, personality, loops);
  }

  // ── Intent handlers ────────────────────────────────────────

  String _greetingReply(DAIResult? dai, DigitalPersonality? personality) {
    final name = personality?.label ?? 'there';
    final score = dai?.score.toStringAsFixed(0) ?? '??';
    return '👋 Hi $name! I\'m your AI wellness coach. Your current addiction '
        'score is $score/100. Ask me anything — I can help with tips to reduce '
        'screen time, explain your scores, or build a healthier phone routine. '
        'Try asking "give me tips" or "explain my score".';
  }

  String _scoreReply(DAIResult? dai) {
    if (dai == null) {
      return '📊 I don\'t have your addiction score yet. Go back to the Home '
          'tab and refresh to generate your report first.';
    }
    final s = dai.score;
    final level = dai.riskLevel.name;
    final breakdown = dai.featureBreakdown.entries
        .map((e) => '• ${_humanize(e.key)}: ${e.value.clamp(0, 100).toStringAsFixed(0)}%')
        .join('\n');
    final unlockLine = '• Phone Unlocks: ${dai.unlockCount} unlocks';
    final fullBreakdown = '$breakdown\n$unlockLine';

    String advice;
    if (s >= 65) {
      advice = '🔴 This is in the HIGH range. Here\'s what\'s driving it:\n'
          '$fullBreakdown\n\n'
          'My recommendation: Set a 30-minute phone-free period right now. '
          'Start with your most-used app and set a daily time limit on it.';
    } else if (s >= 35) {
      advice = '🟡 This is MODERATE. Here\'s the breakdown:\n'
          '$fullBreakdown\n\n'
          'You\'re not in danger, but small adjustments now prevent bad habits. '
          'Try the "one app at a time" rule — close everything except what you need.';
    } else {
      advice = '🟢 This is HEALTHY. Great job! Here\'s your breakdown:\n'
          '$fullBreakdown\n\n'
          'You\'re managing well. Keep it up and check back periodically.';
    }

    return '📊 Your Digital Addiction Index is ${s.toStringAsFixed(0)}/100 '
        '($level).\n\n$advice';
  }

  String _cognitiveReply(CognitiveResult? cog) {
    if (cog == null) {
      return '🧠 No cognitive data available yet. Refresh from the Home tab.';
    }
    final csi = cog.strainIndex;
    final buf = StringBuffer()
      ..writeln('🧠 Your Cognitive Strain Index: ${csi.toStringAsFixed(0)}/100 '
          '(${cog.stateLabel})')
      ..writeln()
      ..writeln('• Mental Fatigue: ${(cog.mentalFatigue * 100).clamp(0, 100).toStringAsFixed(0)}%')
      ..writeln('• Attention Fragmentation: ${(cog.attentionFragmentation * 100).clamp(0, 100).toStringAsFixed(0)}%')
      ..writeln('• Night Drift: ${(cog.nightDrift * 100).clamp(0, 100).toStringAsFixed(0)}%');

    if (csi >= 75) {
      buf.writeln('\n⚠️ Your brain is overloaded. Here\'s a 3-step recovery:');
      buf.writeln('1. Close all apps immediately');
      buf.writeln('2. Do the 20-20-20 rule: look at something 20 feet away for 20 seconds every 20 minutes');
      buf.writeln('3. Take a 15-minute walk without your phone');
    } else if (csi >= 50) {
      buf.writeln('\n💡 You\'re getting tired mentally. Try:');
      buf.writeln('1. Switch to a single task (no multitasking)');
      buf.writeln('2. Put your phone in another room for 10 minutes');
      buf.writeln('3. Take 5 slow deep breaths right now');
    } else {
      buf.writeln('\n✅ Your mind is fresh. Best time to do focused work!');
    }

    return buf.toString();
  }

  String _loopReply(List<LoopPattern> loops) {
    if (loops.isEmpty) {
      return '🔄 No compulsive app-switching detected. You\'re using your '
          'apps with intention — that\'s excellent!';
    }
    final buf = StringBuffer()
      ..writeln('🔄 I detected ${loops.length} compulsive switching pattern(s):')
      ..writeln();

    for (final l in loops.take(3)) {
      buf.writeln('• ${l.description}');
    }

    buf.writeln('\n🛠️ To break the loop cycle:');
    buf.writeln('1. When you catch yourself switching, put the phone face-down for 2 minutes');
    buf.writeln('2. Remove tempting app icons from your home screen');
    buf.writeln('3. Turn on grayscale mode — colourless screens reduce dopamine triggers');
    buf.writeln('4. Set a "one-app rule" — only one app at a time for the next hour');

    return buf.toString();
  }

  String _predictionReply(PredictionResult? pred) {
    if (pred == null) {
      return '🔮 I can\'t predict your trend yet. Use your phone for a while '
          'and come back — I need more data.';
    }
    final buf = StringBuffer()
      ..writeln('🔮 Usage Forecast:')
      ..writeln('• Current risk: ${pred.currentRisk.toStringAsFixed(0)}/100')
      ..writeln('• Predicted in 2 hours: ${pred.predictedRisk2Hr.toStringAsFixed(0)}/100')
      ..writeln('• Trajectory: ${pred.riskTrajectory}')
      ..writeln();

    if (pred.riskTrajectory == 'Rising') {
      buf.writeln('📈 Your usage is trending UP. Without intervention, '
          'your score could reach ${pred.predictedRisk2Hr.toStringAsFixed(0)}. '
          'Act now:');
      buf.writeln('1. Set a timer for 20 minutes, then put your phone away');
      buf.writeln('2. Identify what\'s triggering your phone use right now — boredom? anxiety?');
      buf.writeln('3. Replace the trigger with an offline activity');
    } else if (pred.riskTrajectory == 'Declining') {
      buf.writeln('📉 Great news — your usage is trending DOWN. Keep doing '
          'what you\'re doing. Your score should drop to '
          '${pred.predictedRisk2Hr.toStringAsFixed(0)} in 2 hours.');
    } else {
      buf.writeln('➡️ Your usage is stable. This is your chance to either '
          'maintain or actively improve. Try one small habit change right now.');
    }

    return buf.toString();
  }

  String _personalityReply(DigitalPersonality? p) {
    if (p == null) {
      return '🎭 I haven\'t identified your digital personality yet. '
          'Use your phone normally and check back.';
    }

    final buf = StringBuffer()
      ..writeln('🎭 Your Digital Personality: ${p.emoji} ${p.label}')
      ..writeln(p.description)
      ..writeln();

    switch (p.type) {
      case PersonalityType.binger:
        buf.writeln('📋 Personalised tips for Bingers:');
        buf.writeln('1. Set a 25-minute timer before opening any entertainment app');
        buf.writeln('2. After each session, rate it 1-5 — was it worth your time?');
        buf.writeln('3. Use the "2-episode rule" — never more than 2 in a row');
        buf.writeln('4. Schedule specific "binge windows" rather than spontaneous use');
        break;
      case PersonalityType.explorer:
        buf.writeln('📋 Personalised tips for Explorers:');
        buf.writeln('1. Uninstall apps you haven\'t used in 7 days');
        buf.writeln('2. Batch your curiosity — set a "discovery hour" once a day');
        buf.writeln('3. Before opening a new app, write down why you want to');
        buf.writeln('4. Keep only 1 row of apps on your home screen');
        break;
      case PersonalityType.nightOwl:
        buf.writeln('📋 Personalised tips for Night Owls:');
        buf.writeln('1. Set a hard "phone curfew" 1 hour before bedtime');
        buf.writeln('2. Enable Night Shield or blue light filter after 9 PM');
        buf.writeln('3. Charge your phone outside the bedroom');
        buf.writeln('4. Replace late-night scrolling with an audiobook or music');
        break;
      case PersonalityType.stressScroller:
        buf.writeln('📋 Personalised tips for Stress Scrollers:');
        buf.writeln('1. When you feel the urge, do 3 deep breaths first');
        buf.writeln('2. Keep a stress journal instead of opening your phone');
        buf.writeln('3. Try the 5-4-3-2-1 grounding technique');
        buf.writeln('4. Enable app timers on social media (15 min max)');
        break;
      case PersonalityType.balanced:
        buf.writeln('📋 You\'re well-balanced! To stay on track:');
        buf.writeln('1. Keep monitoring weekly to catch any drift');
        buf.writeln('2. Celebrate your consistency — it\'s rare!');
        buf.writeln('3. Help a friend improve their digital habits');
        break;
    }

    return buf.toString();
  }

  String _actionableTips(DAIResult? dai, CognitiveResult? cog,
      DigitalPersonality? personality, List<LoopPattern> loops) {
    final tips = <String>[];
    final score = dai?.score ?? 0;

    // Score-based tips
    if (score >= 65) {
      tips.addAll([
        '🔴 Your score is high. Start with a 30-minute digital detox RIGHT NOW.',
        '📵 Turn off all non-essential notifications in Settings.',
        '⏰ Set app time limits: 15 min for social media, 30 min for entertainment.',
      ]);
    } else if (score >= 35) {
      tips.addAll([
        '🟡 You\'re at moderate risk. Small changes make a big difference:',
        '📱 Try the "phone stack" game at meals — first to check loses.',
        '🎯 Set a daily screen time goal and track it.',
      ]);
    } else {
      tips.addAll([
        '🟢 You\'re doing well! Here are tips to maintain:',
        '📅 Review your screen time report weekly.',
        '💪 Challenge yourself to beat last week\'s numbers.',
      ]);
    }

    // Cognitive-based tips
    if (cog != null && cog.strainIndex >= 50) {
      tips.add('🧠 Your brain is strained — take a 5-minute eye break using the 20-20-20 rule.');
    }

    // Loop-based tips
    if (loops.isNotEmpty) {
      tips.add('🔄 You\'re stuck in an app-switching loop. Put your phone face-down for 2 minutes.');
    }

    // Personality-based tips
    if (personality != null) {
      switch (personality.type) {
        case PersonalityType.binger:
          tips.add('📺 As a Binger, set a timer before opening any entertainment app.');
          break;
        case PersonalityType.nightOwl:
          tips.add('🦉 As a Night Owl, set a phone curfew 1 hour before bed.');
          break;
        case PersonalityType.stressScroller:
          tips.add('😰 When stress-scrolling, try 3 deep breaths before unlocking.');
          break;
        case PersonalityType.explorer:
          tips.add('🔍 As an Explorer, limit yourself to discovering 1 new app per week.');
          break;
        case PersonalityType.balanced:
          tips.add('⚖️ You\'re balanced — maintain by weekly check-ins.');
          break;
      }
    }

    // Pick top 5 most relevant
    final selected = tips.take(5).join('\n\n');
    return '💡 Here are personalised tips based on your report:\n\n$selected';
  }

  String _sleepAdvice(CognitiveResult? cog, DigitalPersonality? personality) {
    final buf = StringBuffer()
      ..writeln('🌙 Sleep & Phone Hygiene Tips:')
      ..writeln();

    if (cog != null && cog.nightDrift > 0.5) {
      buf.writeln('⚠️ Your night drift score is high '
          '(${(cog.nightDrift * 100).clamp(0, 100).toStringAsFixed(0)}%). '
          'You\'re using your phone too much at night.');
      buf.writeln();
    }

    buf.writeln('1. 📵 No phone 1 hour before bed');
    buf.writeln('2. 🔵 Enable blue light filter after 8 PM');
    buf.writeln('3. 🔋 Charge your phone in another room');
    buf.writeln('4. 📖 Replace scrolling with reading or audiobooks');
    buf.writeln('5. ⏰ Set a bedtime alarm to remind you to put down your phone');

    if (personality?.type == PersonalityType.nightOwl) {
      buf.writeln('\n🦉 As a Night Owl, this is especially important for you. '
          'Try moving your bedtime 15 minutes earlier each week.');
    }

    return buf.toString();
  }

  String _appAdvice(DAIResult? dai) {
    if (dai == null || dai.topApps.isEmpty) {
      return '📱 No app usage data available yet. Keep using your phone '
          'normally and check back later.';
    }

    final buf = StringBuffer()
      ..writeln('📱 Your Most-Used Apps:')
      ..writeln();

    for (var i = 0; i < dai.topApps.length && i < 5; i++) {
      final app = dai.topApps[i];
      final mins = app.totalForeground.inMinutes;
      buf.writeln('${i + 1}. ${app.appName} — $mins min, '
          'opened ${app.openCount} times');
    }

    buf.writeln('\n🛠️ Action plan:');
    if (dai.topApps.isNotEmpty) {
      buf.writeln('1. Set a ${_suggestedLimit(dai.topApps.first.totalForeground)} '
          'daily limit on ${dai.topApps.first.appName}');
    }
    buf.writeln('2. Move addictive apps off your home screen');
    buf.writeln('3. Use app timers in your phone settings');
    buf.writeln('4. Ask yourself "why?" before opening each app');

    return buf.toString();
  }

  String _breakAdvice(DAIResult? dai, CognitiveResult? cog) {
    final score = dai?.score ?? 0;
    final strain = cog?.strainIndex ?? 0;

    String duration;
    if (score >= 65 || strain >= 75) {
      duration = '30 minutes';
    } else if (score >= 35 || strain >= 50) {
      duration = '15 minutes';
    } else {
      duration = '5-10 minutes';
    }

    return '🧘 Digital Break Recommendation: $duration\n\n'
        'Here\'s a structured break plan:\n'
        '1. Put your phone in another room\n'
        '2. Take 5 slow, deep breaths\n'
        '3. Look at something far away for 20 seconds\n'
        '4. Stretch your neck and shoulders\n'
        '5. Drink a glass of water\n'
        '6. If possible, step outside for fresh air\n\n'
        'Set a timer for $duration — you\'ll feel much better after!';
  }

  String _motivationalReply(DAIResult? dai) {
    final quotes = [
      '🌟 "Almost everything will work again if you unplug it for a few minutes — including you."',
      '💪 "Self-control is strength. Calmness is mastery."',
      '🌱 "Small daily improvements are the key to staggering long-term results."',
      '🎯 "The secret of getting ahead is getting started."',
      '✨ "You don\'t have to be perfect — just better than yesterday."',
    ];

    final quote = quotes[_random.nextInt(quotes.length)];
    final score = dai?.score ?? 0;

    if (score < 35) {
      return '$quote\n\n🏆 Your score is ${score.toStringAsFixed(0)}/100 — '
          'you\'re already doing amazing! Keep this momentum going.';
    }
    return '$quote\n\n🙌 Every moment you choose to put your phone down is a win. '
        'I believe in you — let\'s reduce that score together!';
  }

  String _dailyPlanReply(DAIResult? dai, CognitiveResult? cog,
      DigitalPersonality? personality) {
    final score = dai?.score ?? 0;
    final buf = StringBuffer()
      ..writeln('📅 Your Personalised Daily Digital Wellness Plan:')
      ..writeln();

    buf.writeln('☀️ Morning:');
    buf.writeln('• Don\'t check your phone for the first 30 minutes');
    buf.writeln('• Review your screen time goal for the day');
    buf.writeln();

    buf.writeln('🌤️ Daytime:');
    if (score >= 50) {
      buf.writeln('• Set 15-min timers on social apps');
      buf.writeln('• Take a 5-min phone break every hour');
    } else {
      buf.writeln('• Keep current habits — they\'re working!');
      buf.writeln('• Check in with Coach at lunch');
    }
    buf.writeln();

    buf.writeln('🌙 Evening:');
    buf.writeln('• Phone curfew 1 hour before bed');
    buf.writeln('• Enable Do Not Disturb / Focus mode');
    buf.writeln('• Review today\'s screen time');
    buf.writeln();

    buf.writeln('📊 Weekly:');
    buf.writeln('• Compare your scores to last week');
    buf.writeln('• Celebrate improvements, no matter how small');

    return buf.toString();
  }

  String _contextualFallback(DAIResult? dai, CognitiveResult? cog,
      PredictionResult? pred, DigitalPersonality? p, List<LoopPattern> loops) {
    // Provide the most relevant suggestion based on current state
    final score = dai?.score ?? 0;
    final strain = cog?.strainIndex ?? 0;

    if (score >= 65) {
      return _actionableTips(dai, cog, p, loops);
    }
    if (strain >= 75) {
      return _cognitiveReply(cog);
    }
    if (loops.isNotEmpty) {
      return _loopReply(loops);
    }
    if (pred?.riskTrajectory == 'Rising') {
      return _predictionReply(pred);
    }

    final suggestions = [
      'Try asking me:\n• "How is my score?"\n• "Give me tips"\n• "Explain my brain health"\n• "What apps should I limit?"\n• "Make me a daily plan"',
      'I can help with:\n• 📊 Score analysis — "explain my score"\n• 🧠 Brain health — "how is my brain?"\n• 💡 Tips — "give me suggestions"\n• 🔮 Predictions — "what\'s my forecast?"\n• 📅 Planning — "make me a plan"',
    ];

    return '🤖 I\'m here to help you build healthier phone habits!\n\n'
        '${suggestions[_random.nextInt(suggestions.length)]}';
  }

  // ── Helpers ────────────────────────────────────────────────

  bool _matches(String input, List<String> keywords) {
    return keywords.any((k) => input.contains(k));
  }

  String _humanize(String key) {
    return key
        .replaceAll('_', ' ')
        .replaceAllMapped(
            RegExp(r'(^|\s)(\w)'), (m) => '${m[1]}${m[2]!.toUpperCase()}');
  }

  String _suggestedLimit(Duration current) {
    final mins = current.inMinutes;
    if (mins > 120) return '60-minute';
    if (mins > 60) return '30-minute';
    if (mins > 30) return '20-minute';
    return '15-minute';
  }
}
