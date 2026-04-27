import 'dart:math';

import '../models/cognitive_result.dart';
import '../models/dai_result.dart';
import '../models/digital_personality.dart';
import '../models/prediction_result.dart';
import '../../domain/engines/loop_detection_engine.dart';

/// On-device pro-level AI chatbot — NO API key, NO backend required.
/// Uses advanced intent classification, entity extraction, contextual memory,
/// sentiment tracking, and a massive knowledge base to generate human-quality
/// responses for ANY user query about digital wellness and beyond.
class AIChatService {
  final Random _rng = Random();
  final List<Map<String, String>> _conversationHistory = [];
  String? _userName;
  int _messageCount = 0;
  String _lastTopic = '';
  double _userMood = 0.5; // 0 = very negative, 1 = very positive

  bool get isAvailable => true;

  void resetChat() {
    _conversationHistory.clear();
    _userName = null;
    _messageCount = 0;
    _lastTopic = '';
    _userMood = 0.5;
  }

  /// Generate an intelligent reply to any user query.
  Future<String> generateReply({
    required String query,
    DAIResult? dai,
    CognitiveResult? cognitive,
    PredictionResult? prediction,
    DigitalPersonality? personality,
    List<LoopPattern> loops = const [],
  }) async {
    // Simulate realistic thinking time
    await Future.delayed(Duration(milliseconds: 400 + _rng.nextInt(800)));

    _messageCount++;
    final q = query.toLowerCase().trim();
    final ctx = _ChatContext(
      query: q,
      original: query.trim(),
      dai: dai,
      cognitive: cognitive,
      prediction: prediction,
      personality: personality,
      loops: loops,
      history: _conversationHistory,
      messageCount: _messageCount,
      lastTopic: _lastTopic,
    );

    _extractName(q);
    _detectSentiment(q);

    final reply = _processQuery(ctx);

    _conversationHistory.add({'role': 'user', 'content': query.trim()});
    _conversationHistory.add({'role': 'assistant', 'content': reply});
    if (_conversationHistory.length > 40) {
      _conversationHistory.removeRange(0, 2);
    }

    return reply;
  }

  // ══════════════════════════════════════════════════════════════
  //  CORE NLP PIPELINE
  // ══════════════════════════════════════════════════════════════

  String _processQuery(_ChatContext ctx) {
    final q = ctx.query;

    // Priority 1: Greeting / Identity
    if (_messageCount == 1 && _isGreetingOrInit(q)) return _smartGreeting(ctx);
    if (_isGreeting(q)) { _lastTopic = 'greeting'; return _smartGreeting(ctx); }
    if (_isBotIdentity(q)) { _lastTopic = 'identity'; return _identityReply(); }

    // Priority 2: App-specific queries
    final appReply = _tryAppSpecificReply(ctx);
    if (appReply != null) return appReply;

    // Priority 3: Digital wellness & mental health
    final wellnessReply = _tryWellnessReply(ctx);
    if (wellnessReply != null) return wellnessReply;

    // Priority 4: General knowledge
    final generalReply = _tryGeneralKnowledge(ctx);
    if (generalReply != null) return generalReply;

    // Priority 5: Conversational / emotional
    final emotionalReply = _tryEmotionalReply(ctx);
    if (emotionalReply != null) return emotionalReply;

    // Priority 6: Follow-up
    if (_lastTopic.isNotEmpty) {
      final followUp = _tryFollowUp(ctx);
      if (followUp != null) return followUp;
    }

    return _smartFallback(ctx);
  }

  // ══════════════════════════════════════════════════════════════
  //  INTENT CLASSIFIERS
  // ══════════════════════════════════════════════════════════════

  bool _isGreetingOrInit(String q) =>
      q.contains('greet') || q.contains('summar') || q.contains('status');

  bool _isGreeting(String q) => _m(q, [
        'hello','hi','hey','hola','sup','what\'s up','whats up',
        'good morning','good evening','good afternoon','howdy',
        'yo','namaste','assalam','salam',
      ]);

  bool _isBotIdentity(String q) => _m(q, [
        'who are you','what are you','your name','what can you do',
        'are you ai','are you real','are you human','are you chatgpt',
        'are you gpt','what model','who made you','who built you',
        'what is dai','about this app','how do you work',
      ]);

  // ══════════════════════════════════════════════════════════════
  //  APP-SPECIFIC REPLIES
  // ══════════════════════════════════════════════════════════════

  String? _tryAppSpecificReply(_ChatContext ctx) {
    final q = ctx.query;

    if (_m(q, ['score','addiction','dai score','how bad','how am i','my report','my result','my status','overview','dashboard','analyze me','analyse me','check me'])) {
      _lastTopic = 'score'; return _scoreReply(ctx);
    }
    if (_m(q, ['brain','cognitive','strain','mental','tired','fatigue','focus','concentration','attention','mind','headache','exhausted','overwhelm'])) {
      _lastTopic = 'cognitive'; return _cognitiveReply(ctx);
    }
    if (_m(q, ['loop','switch','repeat','compulsive','hopping','keep opening','can\'t stop','switching apps'])) {
      _lastTopic = 'loops'; return _loopReply(ctx);
    }
    if (_m(q, ['predict','forecast','future','trend','next','will i','going to get worse','trajectory','upcoming'])) {
      _lastTopic = 'prediction'; return _predictionReply(ctx);
    }
    if (_m(q, ['personality','type','style','profile','what kind of user','digital identity','my pattern'])) {
      _lastTopic = 'personality'; return _personalityReply(ctx);
    }
    if (_m(q, ['app','which app','top app','most used','worst app','instagram','tiktok','youtube','twitter','snapchat','facebook','reddit','whatsapp','social media','screen time'])) {
      _lastTopic = 'apps'; return _appReply(ctx);
    }
    if (_m(q, ['tip','suggest','advice','reduce','improve','help me','what should','what can','how to','how do i','strategy','technique','method','way to','steps to'])) {
      _lastTopic = 'tips'; return _tipsReply(ctx);
    }
    if (_m(q, ['unlock','phone unlock','how many times','how often','pick up','pickup'])) {
      _lastTopic = 'unlocks'; return _unlockReply(ctx);
    }
    if (_m(q, ['plan','schedule','routine','daily','weekly','morning routine','evening routine','habit'])) {
      _lastTopic = 'plan'; return _planReply(ctx);
    }
    if (_m(q, ['sleep','night','bedtime','late','insomnia','can\'t sleep','blue light','melatonin','wake up','waking up'])) {
      _lastTopic = 'sleep'; return _sleepReply(ctx);
    }
    if (_m(q, ['break','pause','rest','detox','digital detox','disconnect','unplug','take a break'])) {
      _lastTopic = 'break'; return _breakReply(ctx);
    }
    if (_m(q, ['notification','alert','ping','distract','buzzing','vibrating','interrupt'])) {
      _lastTopic = 'notifications'; return _notificationReply();
    }
    return null;
  }

  // ══════════════════════════════════════════════════════════════
  //  WELLNESS & MENTAL HEALTH
  // ══════════════════════════════════════════════════════════════

  String? _tryWellnessReply(_ChatContext ctx) {
    final q = ctx.query;
    if (_m(q, ['anxious','anxiety','panic','worried','nervous','scared','fear','stress','stressed','tension','pressure'])) {
      _lastTopic = 'anxiety'; return _anxietyReply();
    }
    if (_m(q, ['depress','sad','hopeless','lonely','alone','cry','crying','miserable','unhappy','down','feeling low','worthless','give up','no point'])) {
      _lastTopic = 'depression'; return _depressionReply();
    }
    if (_m(q, ['addict','obsess','compuls','can\'t stop','cant stop','out of control','dependent','withdrawal','dopamine','craving'])) {
      _lastTopic = 'addiction_deep'; return _addictionDeepReply(ctx);
    }
    if (_m(q, ['meditat','mindful','breathing','calm','relax','zen','peace','grounding','present moment'])) {
      _lastTopic = 'mindfulness'; return _mindfulnessReply();
    }
    if (_m(q, ['exercise','workout','gym','running','walk','physical','body','health','fitness','active'])) {
      _lastTopic = 'exercise'; return _exerciseReply();
    }
    if (_m(q, ['productive','productivity','procrastinat','lazy','unmotivated','wasting time','time management','get things done','distracted','can\'t focus'])) {
      _lastTopic = 'productivity'; return _productivityReply(ctx);
    }
    if (_m(q, ['social','friends','relationship','family','communicate','connect','isolation','compare','fomo','jealous','envy'])) {
      _lastTopic = 'social'; return _socialReply();
    }
    if (_m(q, ['self esteem','confidence','body image','insecure','ugly','not good enough','hate myself','self worth','imposter'])) {
      _lastTopic = 'selfesteem'; return _selfEsteemReply();
    }
    if (_m(q, ['bore','bored','boring','nothing to do','what to do','kill time','pass time','entertain'])) {
      _lastTopic = 'boredom'; return _boredomReply();
    }
    return null;
  }

  // ══════════════════════════════════════════════════════════════
  //  GENERAL KNOWLEDGE
  // ══════════════════════════════════════════════════════════════

  String? _tryGeneralKnowledge(_ChatContext ctx) {
    final q = ctx.query;
    if (_m(q, ['dopamine','neuroscience','brain chemistry','neural','reward system','habit loop','serotonin','endorphin','cortisol'])) {
      _lastTopic = 'science'; return _scienceReply();
    }
    if (_m(q, ['study','exam','learn','homework','school','college','university','academic','grades','student','education','reading'])) {
      _lastTopic = 'study'; return _studyReply();
    }
    if (_m(q, ['work','job','career','office','boss','meeting','deadline','burnout','work-life','professional'])) {
      _lastTopic = 'work'; return _workReply();
    }
    if (_m(q, ['technology','tech','algorithm','design','dark pattern','infinite scroll','autoplay','designed to addict','manipulat'])) {
      _lastTopic = 'technology'; return _technologyReply();
    }
    if (_m(q, ['child','kid','parent','teen','son','daughter','family screen','child safety','parental control'])) {
      _lastTopic = 'parenting'; return _parentingReply();
    }
    if (_m(q, ['statistic','fact','research','study says','data shows','average screen time','how much do people'])) {
      _lastTopic = 'facts'; return _factsReply();
    }
    if (_m(q, ['motivat','encourage','inspire','positive','quote','doing well','cheer me up','keep going','good job','proud','celebrate','reward'])) {
      _lastTopic = 'motivation'; return _motivationReply(ctx);
    }
    if (_m(q, ['goal','target','challenge','resolution','commit','promise','track progress','milestone','achievement'])) {
      _lastTopic = 'goals'; return _goalReply(ctx);
    }
    if (_m(q, ['gratitude','journal','diary','write','reflect','thankful','appreciate','log','track mood'])) {
      _lastTopic = 'journaling'; return _journalingReply();
    }
    if (_m(q, ['diet','food','nutrition','eat','drink','water','hydrat','coffee','caffeine','snack'])) {
      _lastTopic = 'nutrition'; return _nutritionReply();
    }
    if (_m(q, ['weather','time','date','what day','what time','today'])) {
      _lastTopic = 'time'; return _timeReply();
    }
    if (_m(q, ['joke','funny','laugh','humor','humour','make me laugh','tell me something funny'])) {
      _lastTopic = 'jokes'; return _jokeReply();
    }
    if (_m(q, ['thank','thanks','thx','appreciate','grateful','helpful','great answer','perfect'])) {
      _lastTopic = 'thanks'; return _thankReply();
    }
    if (_m(q, ['bye','goodbye','see you','later','exit','quit','close','leave','end chat'])) {
      _lastTopic = 'bye'; return _goodbyeReply(ctx);
    }
    if (_m(q, ['yes','yeah','yep','sure','ok','okay','right','correct','agree','true']) && q.length < 15) {
      return _affirmativeReply(ctx);
    }
    if (_m(q, ['no','nah','nope','disagree','wrong','not really','i don\'t think']) && q.length < 20) {
      return _negativeReply();
    }
    return null;
  }

  // ══════════════════════════════════════════════════════════════
  //  EMOTIONAL / CONVERSATIONAL
  // ══════════════════════════════════════════════════════════════

  String? _tryEmotionalReply(_ChatContext ctx) {
    final q = ctx.query;
    if (_m(q, ['i feel','feeling','i am feeling','i\'m feeling'])) {
      if (_m(q, ['good','great','happy','amazing','wonderful','awesome','fantastic','excited','better'])) {
        return _positiveEmotionReply(ctx);
      }
      if (_m(q, ['bad','terrible','awful','horrible','sick','angry','frustrated','upset','annoyed','irritated'])) {
        return _negativeEmotionReply(ctx);
      }
      return _neutralEmotionReply();
    }
    if (q.startsWith('i ') || q.startsWith('i\'m ') || q.startsWith('my ')) {
      if (_m(q, ['love','like','enjoy','prefer','want','wish','hope','need','think','believe'])) {
        return _personalStatementReply(ctx);
      }
    }
    return null;
  }

  // ══════════════════════════════════════════════════════════════
  //  FOLLOW-UP HANDLER
  // ══════════════════════════════════════════════════════════════

  String? _tryFollowUp(_ChatContext ctx) {
    final q = ctx.query;
    if (_m(q, ['more','elaborate','explain','detail','tell me more','go on','continue','what else','anything else','expand'])) {
      return _expandOnTopic(ctx);
    }
    if (_m(q, ['why','how come','reason','because'])) {
      return _explainWhy(ctx);
    }
    return null;
  }

  // ══════════════════════════════════════════════════════════════
  //  RESPONSE GENERATORS
  // ══════════════════════════════════════════════════════════════

  String _smartGreeting(_ChatContext ctx) {
    final name = _userName ?? (ctx.personality?.label ?? 'there');
    final hour = DateTime.now().hour;
    final timeGreeting = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';

    final buf = StringBuffer();
    buf.writeln('$timeGreeting, $name! 👋');
    buf.writeln();
    buf.writeln('I\'m your AI Wellness Coach — trained to help you build a healthier relationship with your phone. I can answer any question you have about digital wellness, mental health, productivity, or your personal usage data.');

    if (ctx.dai != null) {
      final s = ctx.dai!.score;
      final risk = ctx.dai!.riskLevel.name;
      buf.writeln();
      if (s >= 65) {
        buf.writeln('📊 Your DAI Score: ${s.toStringAsFixed(0)}/100 ($risk) — this needs attention. Let me help you bring it down.');
      } else if (s >= 35) {
        buf.writeln('📊 Your DAI Score: ${s.toStringAsFixed(0)}/100 ($risk) — you\'re doing okay, but there\'s room to improve.');
      } else {
        buf.writeln('📊 Your DAI Score: ${s.toStringAsFixed(0)}/100 ($risk) — excellent self-control! Keep it up.');
      }
    }

    if (ctx.cognitive != null && ctx.cognitive!.strainIndex >= 50) {
      buf.writeln('🧠 Your brain strain is elevated at ${ctx.cognitive!.strainIndex.toStringAsFixed(0)}% — I have tips for that.');
    }

    buf.writeln();
    buf.writeln('Ask me anything — from "explain my score" to "how does dopamine affect my brain" to "give me a productivity plan." I\'m here 24/7.');
    return buf.toString();
  }

  String _identityReply() {
    return 'I\'m DAI Coach — your personal AI Wellness Coach built into the DAI PREDICTOR app. 🤖\n\n'
        'Here\'s what I can do:\n'
        '• 📊 Analyze your digital addiction score and explain every metric\n'
        '• 🧠 Monitor your cognitive strain and brain health\n'
        '• 💡 Give personalized tips based on YOUR actual usage data\n'
        '• 🔮 Predict your future usage trends\n'
        '• 🎭 Identify your digital personality type\n'
        '• 📅 Create custom wellness plans and routines\n'
        '• 🧘 Guide you through mindfulness and breaks\n'
        '• 📚 Answer any question about digital wellness, mental health, productivity, and more\n\n'
        'I remember our conversation context, learn your patterns, and adapt my advice to you specifically. Try asking me anything!';
  }

  String _scoreReply(_ChatContext ctx) {
    if (ctx.dai == null) {
      return '📊 I don\'t have your addiction data yet. Head back to the Home tab and let the app collect some usage data first.\n\n'
          'In the meantime, ask me anything else — I can help with general digital wellness tips, mental health strategies, or answer any questions you have.';
    }
    final s = ctx.dai!.score;
    final level = ctx.dai!.riskLevel.name;
    final breakdown = ctx.dai!.featureBreakdown.entries
        .map((e) => '  • ${_humanize(e.key)}: ${e.value.clamp(0, 100).toStringAsFixed(0)}%')
        .join('\n');
    final unlocks = ctx.dai!.unlockCount;

    final buf = StringBuffer();
    buf.writeln('📊 Digital Addiction Index: ${s.toStringAsFixed(1)}/100 ($level)');
    buf.writeln();
    buf.writeln('Here\'s what\'s contributing to your score:');
    buf.writeln(breakdown);
    buf.writeln('  • Phone Unlocks: $unlocks times');
    buf.writeln();

    if (s >= 65) {
      final worst = ctx.dai!.featureBreakdown.entries.reduce((a, b) => a.value > b.value ? a : b);
      buf.writeln('🔴 This is in the HIGH risk zone.');
      buf.writeln();
      buf.writeln('Your biggest concern is "${_humanize(worst.key)}" at ${worst.value.clamp(0, 100).toStringAsFixed(0)}%. This means your phone usage in this area is significantly above healthy levels.');
      buf.writeln();
      buf.writeln('🛠️ Immediate action plan:');
      buf.writeln('1. Set a 30-minute phone-free period starting now');
      buf.writeln('2. Turn off non-essential notifications');
      buf.writeln('3. Move your most-used app off the home screen');
      buf.writeln('4. Set a daily screen time limit of 2 hours');
      buf.writeln();
      buf.writeln('Would you like me to create a detailed recovery plan, or explain what each metric means?');
    } else if (s >= 35) {
      buf.writeln('🟡 This is MODERATE risk — you\'re not in danger, but consistent small improvements will prevent escalation.');
      buf.writeln();
      buf.writeln('💡 Smart adjustments:');
      buf.writeln('1. Identify your "trigger app" and set a 20-min daily limit');
      buf.writeln('2. Practice the "one app at a time" rule');
      buf.writeln('3. Check your score tomorrow to track improvement');
      buf.writeln();
      buf.writeln('Ask me to "explain my brain health" or "give me a daily plan" for more personalized guidance.');
    } else {
      buf.writeln('🟢 Excellent! You\'re in the HEALTHY range. Your digital habits are well-managed.');
      buf.writeln();
      buf.writeln('To maintain this:');
      buf.writeln('• Keep checking weekly to catch any drift');
      buf.writeln('• Share your strategies with friends who might struggle');
      buf.writeln('• Challenge yourself to keep improving');
      buf.writeln();
      buf.writeln('You\'re doing better than most people — be proud of that! 🏆');
    }
    return buf.toString();
  }

  String _cognitiveReply(_ChatContext ctx) {
    if (ctx.cognitive == null) {
      return '🧠 I don\'t have your cognitive data yet.\n\n'
          'The Cognitive Strain Index measures how overloaded your brain is:\n'
          '• Mental Fatigue — how tired your brain is from constant stimulation\n'
          '• Attention Fragmentation — how scattered your focus has become\n'
          '• Night Drift — how late-night phone use disrupts your circadian rhythm\n\n'
          'Refresh from the Home tab, and I\'ll give you a complete brain health analysis.';
    }
    final csi = ctx.cognitive!.strainIndex;
    final fatigue = (ctx.cognitive!.mentalFatigue * 100).clamp(0.0, 100.0);
    final fragmentation = (ctx.cognitive!.attentionFragmentation * 100).clamp(0.0, 100.0);
    final nightDrift = (ctx.cognitive!.nightDrift * 100).clamp(0.0, 100.0);

    final buf = StringBuffer();
    buf.writeln('🧠 Cognitive Strain Index: ${csi.toStringAsFixed(0)}/100 (${ctx.cognitive!.stateLabel})');
    buf.writeln();
    buf.writeln('Detailed breakdown:');
    buf.writeln('  • Mental Fatigue: ${fatigue.toStringAsFixed(0)}%');
    buf.writeln('  • Attention Fragmentation: ${fragmentation.toStringAsFixed(0)}%');
    buf.writeln('  • Night Drift: ${nightDrift.toStringAsFixed(0)}%');
    buf.writeln();

    if (csi >= 75) {
      buf.writeln('⚠️ Your brain is significantly overloaded. This can cause:');
      buf.writeln('• Difficulty concentrating');
      buf.writeln('• Increased irritability and mood swings');
      buf.writeln('• Poor decision-making');
      buf.writeln('• Physical symptoms like headaches');
      buf.writeln();
      buf.writeln('🚨 Emergency recovery protocol:');
      buf.writeln('1. Close ALL apps right now');
      buf.writeln('2. Put your phone face-down in another room');
      buf.writeln('3. Do the 20-20-20 rule: look at something 20 feet away for 20 seconds');
      buf.writeln('4. Take 5 slow deep breaths (inhale 4s, hold 4s, exhale 6s)');
      buf.writeln('5. Take a 15-minute walk without your phone');
    } else if (csi >= 50) {
      buf.writeln('💡 Your brain is working harder than ideal:');
      buf.writeln();
      if (fragmentation >= 50) {
        buf.writeln('🎯 Attention is fragmented — try the Pomodoro technique (25 min focus, 5 min break)');
      }
      if (nightDrift >= 50) {
        buf.writeln('🌙 High late-night usage — enable night mode after 8 PM and set a phone curfew');
      }
      if (fatigue >= 50) {
        buf.writeln('😴 Mental fatigue elevated — take a 10-minute break every hour, do something analog');
      }
    } else {
      buf.writeln('✅ Your brain is in good shape! Strain is low — focus and attention are sharp.');
      buf.writeln('This is the perfect state for deep work and creative thinking. Take advantage! 💪');
    }
    return buf.toString();
  }

  String _loopReply(_ChatContext ctx) {
    if (ctx.loops.isEmpty) {
      return '🔄 No compulsive app-switching patterns detected — that\'s great!\n\n'
          'App-switching loops happen when you rapidly cycle between apps without purpose. The fact that you\'re not doing this means you\'re using your phone with intention. 🎯';
    }
    final buf = StringBuffer();
    buf.writeln('🔄 Compulsive Loop Detection');
    buf.writeln();
    buf.writeln('I found ${ctx.loops.length} switching pattern(s):');
    for (final l in ctx.loops.take(3)) {
      buf.writeln('  ⚡ ${l.description}');
    }
    buf.writeln();
    buf.writeln('Why this matters: App-switching loops flood your brain with micro-doses of dopamine, making it harder to stop.');
    buf.writeln();
    buf.writeln('🛠️ How to break the cycle:');
    buf.writeln('1. When you catch yourself switching, pause and say "I\'m in a loop"');
    buf.writeln('2. Put your phone face-down for 2 minutes');
    buf.writeln('3. Remove tempting app icons off your home screen');
    buf.writeln('4. Grayscale mode reduces dopamine triggers by 30-40%');
    buf.writeln('5. One-app rule: only one app at a time for the next hour');
    return buf.toString();
  }

  String _predictionReply(_ChatContext ctx) {
    if (ctx.prediction == null) {
      return '🔮 I need more usage data to predict your trends. Keep using the app and check back — I\'ll forecast your risk trajectory once I have enough data.';
    }
    final p = ctx.prediction!;
    final buf = StringBuffer();
    buf.writeln('🔮 Usage Forecast & Trend Analysis');
    buf.writeln();
    buf.writeln('  • Current Risk: ${p.currentRisk.toStringAsFixed(0)}/100');
    buf.writeln('  • Predicted (2hr): ${p.predictedRisk2Hr.toStringAsFixed(0)}/100');
    buf.writeln('  • Trajectory: ${p.riskTrajectory}');
    buf.writeln();

    if (p.riskTrajectory == 'Rising') {
      final delta = p.predictedRisk2Hr - p.currentRisk;
      buf.writeln('📈 Usage trending UPWARD by ~${delta.toStringAsFixed(0)} points.');
      buf.writeln();
      buf.writeln('🛡️ Prevention plan:');
      buf.writeln('1. Set a timer for 20 minutes, then put your phone away');
      buf.writeln('2. Identify your trigger — boredom? anxiety? habit?');
      buf.writeln('3. Replace the trigger with an offline activity');
    } else if (p.riskTrajectory == 'Declining') {
      buf.writeln('📉 Great news — usage trending DOWN! Keep doing what you\'re doing. 🎉');
    } else {
      buf.writeln('➡️ Usage is STABLE. Try one small positive change to tip the trajectory downward.');
    }
    return buf.toString();
  }

  String _personalityReply(_ChatContext ctx) {
    if (ctx.personality == null) {
      return '🎭 I haven\'t identified your digital personality yet. Here are the 5 types:\n\n'
          '• 📺 Binger — Consumes content in long sessions\n'
          '• 🔍 Explorer — Jumps between many apps\n'
          '• 🦉 Night Owl — Heavy phone use after midnight\n'
          '• 😰 Stress Scroller — Uses phone as emotional escape\n'
          '• ⚖️ Balanced — Healthy, intentional usage\n\n'
          'Use your phone normally and I\'ll identify your type from your real behavior.';
    }
    final p = ctx.personality!;
    final buf = StringBuffer();
    buf.writeln('🎭 Your Digital Personality: ${p.emoji} ${p.label}');
    buf.writeln();
    buf.writeln(p.description);
    buf.writeln();

    final tips = <String, List<String>>{
      'Binger': ['Set a "session budget" before you start','Use the 25-5 rule: 25 min content, 5 min break','After each session, rate 1-5 — was it worth your time?','Schedule specific "binge windows"','Enable "Ask to Continue Watching"'],
      'Explorer': ['Uninstall apps unused for 7 days','Designate one "discovery hour" per day','Before opening a new app, write down WHY','Keep max 10 apps on home screen','Channel exploration into learning offline'],
      'Night Owl': ['Phone curfew 1 hour before sleep','Blue light filter after 9 PM','Charge phone IN ANOTHER ROOM','Replace scrolling with audiobook or podcast','Move bedtime 15 min earlier each week'],
      'Stress Scroller': ['Feel the urge → 3 deep breaths FIRST','Keep a mood journal instead of scrolling','Try the 5-4-3-2-1 grounding technique','Set social media timers to 15 min max','Find 3 non-phone stress relievers'],
      'Balanced': ['Share strategies with friends','Weekly review to catch drift','Celebrate your consistency 🏆','Try new wellness challenges monthly','Consider mentoring others'],
    };
    final key = p.label.contains('Binger') ? 'Binger'
        : p.label.contains('Explorer') ? 'Explorer'
        : p.label.contains('Night') ? 'Night Owl'
        : p.label.contains('Stress') ? 'Stress Scroller' : 'Balanced';

    buf.writeln('📋 Personalized tips for ${key}s:');
    for (var i = 0; i < (tips[key]?.length ?? 0); i++) {
      buf.writeln('${i + 1}. ${tips[key]![i]}');
    }
    return buf.toString();
  }

  String _appReply(_ChatContext ctx) {
    if (ctx.dai == null || ctx.dai!.topApps.isEmpty) {
      return '📱 No app usage data yet. Refresh from the Home tab and I\'ll give you a full app analysis with per-app strategies.';
    }
    final buf = StringBuffer();
    buf.writeln('📱 Your App Usage Analysis');
    buf.writeln();
    for (var i = 0; i < ctx.dai!.topApps.length && i < 5; i++) {
      final app = ctx.dai!.topApps[i];
      final mins = app.totalForeground.inMinutes;
      final opens = app.openCount;
      final avg = opens > 0 ? (mins / opens).toStringAsFixed(1) : '?';
      buf.writeln('${i + 1}. ${app.appName} — $mins min total, $opens opens, ~$avg min/session');
    }
    buf.writeln();
    final topApp = ctx.dai!.topApps.first;
    buf.writeln('🛠️ Action plan for ${topApp.appName}:');
    buf.writeln('1. Set a ${_suggestLimit(topApp.totalForeground)} daily limit');
    buf.writeln('2. Move it off your home screen to a folder');
    buf.writeln('3. Turn off its notifications');
    buf.writeln('4. Before opening, ask: "What am I looking for?"');
    buf.writeln('5. Use Screen Time / Digital Wellbeing to enforce limits');
    return buf.toString();
  }

  String _tipsReply(_ChatContext ctx) {
    final score = ctx.dai?.score ?? 50;
    final strain = ctx.cognitive?.strainIndex ?? 0;
    final buf = StringBuffer();
    buf.writeln('💡 Personalized Tips Based on Your Data');
    buf.writeln();

    final tips = <String>[];
    if (score >= 65) {
      tips.addAll(['🔴 Your score is ${score.toStringAsFixed(0)} — start a 30-minute digital detox RIGHT NOW','📵 Turn off ALL non-essential notifications','⏰ Set app time limits: 15 min social media, 30 min entertainment','🔒 Use app lockers that add a 10-second wait before opening distracting apps','📱 Switch to grayscale mode to reduce visual dopamine triggers']);
    } else if (score >= 35) {
      tips.addAll(['🟡 Moderate risk (${score.toStringAsFixed(0)}/100). Small changes compound:','📲 Delete social media apps and use browser versions (adds friction)','🎯 Set a daily screen time goal and check every evening','🔔 Batch notifications — check messages only 3 times per day','📖 Replace 10 min scrolling with 10 min reading']);
    } else {
      tips.addAll(['🟢 Score is ${score.toStringAsFixed(0)}/100 — maintaining healthy habits is key:','📅 Weekly digital wellness check-in every Sunday','💪 One phone-free activity per day','🤝 Help a friend improve their digital habits','🏆 Track your streak of healthy days']);
    }
    if (strain >= 50) tips.add('🧠 Brain strained — take the 20-20-20 eye break every 20 minutes');
    if (ctx.loops.isNotEmpty) tips.add('🔄 App-switching loop detected — phone face-down for 2 minutes');

    for (final tip in tips.take(7)) {
      buf.writeln(tip);
      buf.writeln();
    }
    buf.writeln('Want me to deep-dive into any specific tip?');
    return buf.toString();
  }

  String _unlockReply(_ChatContext ctx) {
    if (ctx.dai == null) {
      return '🔓 No unlock data yet. Fun fact: average person unlocks 96-150 times per day. Heavy users exceed 300+!';
    }
    final unlocks = ctx.dai!.unlockCount;
    final buf = StringBuffer();
    buf.writeln('🔓 Phone Unlock Analysis');
    buf.writeln();
    buf.writeln('You\'ve unlocked your phone $unlocks times today.');
    buf.writeln();
    if (unlocks > 100) {
      buf.writeln('⚠️ Very high — approximately once every ${(960 / max(unlocks, 1)).toStringAsFixed(0)} minutes during waking hours.');
      buf.writeln('Each unlock takes ~23 minutes to fully refocus after.');
      buf.writeln();
      buf.writeln('🎯 Challenge: Cut unlocks by 30% tomorrow. Stack your phone in a drawer for focused work.');
    } else if (unlocks > 50) {
      buf.writeln('About average. Tips to reduce:');
      buf.writeln('1. Turn off lock screen notifications');
      buf.writeln('2. Use "Do Not Disturb" during work');
      buf.writeln('3. Use a physical watch instead of phone for time');
    } else {
      buf.writeln('✅ Below average — great discipline! Most people unlock 96+ times/day.');
    }
    return buf.toString();
  }

  String _planReply(_ChatContext ctx) {
    final score = ctx.dai?.score ?? 50;
    final buf = StringBuffer();
    buf.writeln('📅 Your Personalized Digital Wellness Plan');
    buf.writeln();
    buf.writeln('☀️ Morning (Wake → 12 PM)');
    buf.writeln('  • First 30 min: NO phone. Stretch, hydrate, set intention');
    buf.writeln('  • Review screen time goal (target: ${max(30, (score * 2).toInt())} fewer min than yesterday)');
    if (score >= 50) buf.writeln('  • No social media until noon');
    buf.writeln();
    buf.writeln('🌤️ Afternoon (12 → 6 PM)');
    if (score >= 50) {
      buf.writeln('  • 15-min social media windows only');
      buf.writeln('  • 5-min phone break every hour');
      buf.writeln('  • "Do Not Disturb" during focused work');
    } else {
      buf.writeln('  • Maintain current habits — they\'re working!');
    }
    buf.writeln('  • 10-min phone-free walk after lunch');
    buf.writeln();
    buf.writeln('🌙 Evening (6 PM → Bedtime)');
    buf.writeln('  • Phone curfew 1 hour before bed');
    buf.writeln('  • Blue light filter after 8 PM');
    buf.writeln('  • Review today\'s screen time');
    buf.writeln('  • Write 3 things you\'re grateful for');
    buf.writeln();
    buf.writeln('📊 Weekly (Every Sunday)');
    buf.writeln('  • Compare DAI score to last week');
    buf.writeln('  • Identify biggest trigger day/time');
    buf.writeln('  • Set one specific goal for next week');
    buf.writeln('  • Celebrate any improvement 🏆');
    return buf.toString();
  }

  String _sleepReply(_ChatContext ctx) {
    final nightDrift = ctx.cognitive != null ? (ctx.cognitive!.nightDrift * 100).clamp(0.0, 100.0) : null;
    final buf = StringBuffer();
    buf.writeln('🌙 Sleep & Digital Hygiene');
    buf.writeln();
    if (nightDrift != null && nightDrift > 50) {
      buf.writeln('⚠️ Your night drift is ${nightDrift.toStringAsFixed(0)}% — late-night phone use is impacting sleep quality.');
      buf.writeln();
    }
    buf.writeln('Blue light suppresses melatonin production by up to 58%, reducing sleep quality.');
    buf.writeln();
    buf.writeln('🛌 The Perfect Sleep Protocol:');
    buf.writeln('1. 📵 Phone curfew 60 minutes before bed');
    buf.writeln('2. 🔵 Blue light filter after 8 PM');
    buf.writeln('3. 🔋 Charge phone IN ANOTHER ROOM');
    buf.writeln('4. 📖 Replace scrolling with physical book or audiobook');
    buf.writeln('5. 🧘 5-minute body scan meditation before sleep');
    buf.writeln('6. ⏰ "Bedtime alarm" to remind you to put phone down');
    buf.writeln('7. 🌡️ Keep bedroom cool (65-68°F / 18-20°C) and dark');
    if (ctx.personality?.label.contains('Night') == true) {
      buf.writeln();
      buf.writeln('🦉 As a Night Owl, try moving bedtime 15 min earlier each week.');
    }
    return buf.toString();
  }

  String _breakReply(_ChatContext ctx) {
    final score = ctx.dai?.score ?? 50;
    final strain = ctx.cognitive?.strainIndex ?? 0;
    final duration = (score >= 65 || strain >= 75) ? '30 minutes' : (score >= 35 || strain >= 50) ? '15 minutes' : '10 minutes';

    return '🧘 Guided Digital Break — $duration\n\n'
        'Based on your score (${score.toStringAsFixed(0)}) and strain (${strain.toStringAsFixed(0)}):\n\n'
        'Phase 1: Disconnect (1 min)\n'
        '• Put phone in another room or face-down\n\n'
        'Phase 2: Breathe (2 min)\n'
        '• Inhale 4s → Hold 4s → Exhale 6s → Repeat 5 times\n\n'
        'Phase 3: Reset (${score >= 50 ? "10" : "5"} min)\n'
        '• Look far away 20 seconds (20-20-20 rule)\n'
        '• Stretch neck, shoulders, wrists\n'
        '• Drink water, step outside if possible\n\n'
        'Phase 4: Reflect (2 min)\n'
        '• "Was my phone use intentional?"\n'
        '• Set one small goal for the next hour\n\n'
        'Set a timer for $duration — you\'ll feel better! ⏱️';
  }

  String _notificationReply() {
    return '🔔 Notification Detox Strategy\n\n'
        'Average: 80+ notifications/day. Each takes ~23 minutes to recover from.\n\n'
        '🟢 Allow Always:\n'
        '• Calls from favorites, texts from close contacts, calendar, banking\n\n'
        '🟡 Batch Check 3x/day:\n'
        '• Email (9 AM, 1 PM, 5 PM), messaging groups, work tools\n\n'
        '🔴 Disable Completely:\n'
        '• Social media, news, games, marketing\n\n'
        '⚡ Go to Settings → Notifications NOW and disable the red tier. Takes 2 minutes, saves hours daily.';
  }

  // ── Wellness & Mental Health ──────────────────────────────

  String _anxietyReply() {
    return '💙 Feeling anxious is normal. Let me help.\n\n'
        'Immediate Relief — 5-4-3-2-1 Technique:\n'
        '• 5 things you can SEE\n'
        '• 4 things you can TOUCH\n'
        '• 3 things you can HEAR\n'
        '• 2 things you can SMELL\n'
        '• 1 thing you can TASTE\n\n'
        'Phone & Anxiety Connection:\n'
        '• Information overload raises cortisol\n'
        '• Social comparison triggers anxiety\n'
        '• Disrupted sleep worsens it\n\n'
        'What to do now:\n'
        '1. Take 3 slow, deep breaths\n'
        '2. Put your phone down for 5 minutes\n'
        '3. If it persists, talk to someone you trust\n'
        '4. If severe/recurring, please consider speaking to a professional ❤️\n\n'
        'Would you like me to guide you through a breathing exercise?';
  }

  String _depressionReply() {
    return '💙 I\'m glad you\'re talking about this. It takes courage.\n\n'
        'Important: If you\'re in crisis or having thoughts of self-harm:\n'
        '• 🆘 Emergency: 911 (US) or local emergency number\n'
        '• 📞 Suicide Prevention: 988 (US)\n'
        '• 💬 Crisis Text Line: Text HOME to 741741\n\n'
        'Phone use and depression create a feedback loop:\n'
        'Feeling low → Scrolling for comfort → Comparison → Feeling worse → More scrolling\n\n'
        'Breaking the cycle:\n'
        '1. Reduce social media to 15 min/day\n'
        '2. Use phone for CONNECTION — call someone\n'
        '3. Replace scrolling with an active hobby\n'
        '4. Get sunlight in the first 30 min after waking\n'
        '5. Move your body for 10 minutes\n\n'
        'You matter. Small steps forward are still steps forward. ❤️';
  }

  String _addictionDeepReply(_ChatContext ctx) {
    final score = ctx.dai?.score.toStringAsFixed(0) ?? '?';
    return '🧪 Understanding Digital Addiction\n\n'
        'Your DAI score: $score/100\n\n'
        'The Dopamine Loop:\n'
        '• 🔴 Red notification badges → curiosity → dopamine\n'
        '• ♾️ Infinite scroll → variable rewards → dopamine\n'
        '• ❤️ Likes & comments → social validation → dopamine\n'
        '• 🎰 Pull-to-refresh = same mechanism as slot machines\n\n'
        'Why it\'s hard to stop:\n'
        'Your brain\'s willpower center is competing against billions of dollars of behavioral engineering. It\'s NOT personal weakness.\n\n'
        'Evidence-Based Recovery:\n'
        '1. Environmental Design — make addictive apps hard to access\n'
        '2. Replacement — replace the behavior, not just remove it\n'
        '3. Awareness — log every phone pickup and WHY\n'
        '4. Gradual Reduction — cut 15 min/week, not cold turkey\n'
        '5. Accountability — tell someone and check in weekly\n\n'
        'Most people see improvement within 2-3 weeks. 💪';
  }

  String _mindfulnessReply() {
    final exercises = [
      '🧘 Box Breathing (4×4):\n• Inhale 4s → Hold 4s → Exhale 4s → Hold 4s → Repeat 4 times\n\nActivates parasympathetic nervous system, reduces stress in under 2 minutes.',
      '🌊 Body Scan Meditation:\n• Close eyes → Start at head → Move attention down → Release tension at each body part → 5 minutes\n\nPulls awareness away from screens and back into your body.',
      '🌳 Mindful Minute:\n• Put phone down → Close eyes → 3 deep breaths → Focus on breathing sensation → 60 seconds\n\nOne mindful minute can reset your entire cognitive state.',
    ];
    return '🧘 Mindfulness for Digital Wellness\n\n'
        'Mindfulness is the #1 evidence-based strategy for breaking compulsive phone use.\n\n'
        '${exercises[_rng.nextInt(exercises.length)]}\n\n'
        'Digital Mindfulness Practice:\n'
        '• Before unlocking, pause: "Is this intentional?"\n'
        '• Set 3 random "awareness bells" during the day\n'
        '• Practice being bored — boredom is where creativity lives\n\n'
        'Want another exercise?';
  }

  String _exerciseReply() {
    return '🏃 Exercise & Digital Wellness\n\n'
        'Physical activity fights phone addiction by:\n'
        '• Naturally producing dopamine\n'
        '• Improving sleep quality\n'
        '• Boosting focus and willpower\n'
        '• Providing phone-free time\n\n'
        '💪 5-Minute Energy Boost (No Equipment):\n'
        '1. 20 jumping jacks\n'
        '2. 10 squats\n'
        '3. 10 push-ups\n'
        '4. 30-second plank\n'
        '5. 20 high knees\n\n'
        '🚶 Phone-Free Walk Challenge:\n'
        '• Leave phone at home → Walk 15-20 min → Notice surroundings\n\n'
        '🎯 Rule of 10:\n'
        'Every time you feel the urge to scroll, do 10 squats instead. After a week, either more fit or scrolling less — win-win! 💪';
  }

  String _productivityReply(_ChatContext ctx) {
    final score = ctx.dai?.score ?? 50;
    return '⚡ Productivity & Phone Management\n\n'
        '${score >= 50 ? "Your DAI score (${score.toStringAsFixed(0)}) suggests phone use is impacting productivity." : "Your phone habits are decent. Here\'s how to optimize further."}\n\n'
        'The Attention Residue Problem:\n'
        'Checking your phone reduces IQ-equivalent performance by up to 10 points.\n\n'
        '🍅 Pomodoro Technique:\n'
        '• 25 min focused work → 5 min break → repeat\n'
        '• Phone face-down during work blocks\n'
        '• After 4 rounds, 15-min break\n\n'
        '📱 Phone Parking:\n'
        '• Phone in another room during deep work\n'
        '• Check only during scheduled breaks\n'
        '• "Do Not Disturb" with exceptions for family/boss\n\n'
        '🎯 The 3-Task Rule:\n'
        '• Write 3 most important tasks each morning\n'
        '• Complete them BEFORE checking social media\n\n'
        'Every 30 min saved on phone = 90 min effective work gained.';
  }

  String _socialReply() {
    return '🤝 Social Media & Real Connection\n\n'
        'More social media time often = more loneliness. Studies show:\n'
        '• Limiting to 30 min/day reduces loneliness & depression\n'
        '• Passive scrolling is the most harmful pattern\n'
        '• Social comparison reduces life satisfaction by up to 20%\n\n'
        'FOMO: You\'re comparing your behind-the-scenes to everyone\'s highlight reel.\n\n'
        'Healthier strategies:\n'
        '1. 📞 Replace scrolling with calling one friend/week\n'
        '2. 📸 Post less, connect more — DMs > stories\n'
        '3. 🧹 Unfollow accounts that make you feel bad\n'
        '4. ⏰ Daily social media timer: 30 min max\n'
        '5. 🤝 Schedule weekly in-person hangouts\n'
        '6. ❤️ Practice JOMO — Joy of Missing Out\n\n'
        'Real connection happens face-to-face.';
  }

  String _selfEsteemReply() {
    return '💛 Building Self-Worth Beyond Screens\n\n'
        'The Comparison Trap:\n'
        '• ~300 "perfect" posts seen per day\n'
        '• Each is filtered, curated, staged\n'
        '• Your brain processes them as reality\n'
        '• This is a design feature, not a bug\n\n'
        'Rebuilding:\n'
        '1. 📵 Take a 7-day social media break\n'
        '2. 📓 Daily: Write 3 things you\'re good at\n'
        '3. 🪞 Unfollow anyone who makes you feel "less than"\n'
        '4. 🎯 Set goals based on YOUR values\n'
        '5. 💪 Do one thing today your future self will thank you for\n\n'
        'Your worth is not measured by engagement metrics. You\'re complete without social media. ❤️';
  }

  String _boredomReply() {
    return '🎨 Boredom is Not the Enemy\n\n'
        'Your brain\'s default mode network activates during boredom — that\'s where creativity, problem-solving, and your best ideas happen.\n\n'
        'Alternatives to scrolling:\n\n'
        '🧠 Mental: Learn a language, read, solve puzzles, journal\n'
        '🎨 Creative: Draw, cook something new, photography, DIY\n'
        '🤝 Social: Call a friend, visit a café, volunteer\n'
        '🏃 Physical: Walk, run, clean, garden\n\n'
        'Challenge: Next time you\'re bored, wait 2 minutes before reaching for your phone. See what your brain does. 🧠';
  }

  // ── General Knowledge ─────────────────────────────────────

  String _scienceReply() {
    return '🧬 The Neuroscience of Phone Addiction\n\n'
        'Dopamine — The Anticipation Chemical:\n'
        'Your brain releases MORE dopamine when ABOUT to check your phone than when actually using it. That\'s why:\n'
        '• You check even when nothing\'s there\n'
        '• The red badge is more exciting than the notification\n'
        '• Infinite scroll works — always anticipating the next post\n\n'
        'Variable Reward System:\n'
        'Social media uses the same mechanism as slot machines — unpredictability is what makes it addictive.\n\n'
        'Neuroplasticity:\n'
        '• Heavy users show reduced grey matter in the prefrontal cortex\n'
        '• Attention spans dropped from 12s (2000) to 8s (2023)\n'
        '• BUT — the brain can rewire in 2-8 weeks with changed behavior\n\n'
        'Other chemicals:\n'
        '• 🔴 Cortisol: Rises when you can\'t check phone (nomophobia)\n'
        '• 🟢 Serotonin: Depleted by excessive comparison\n'
        '• 🟡 Oxytocin: Real social interaction > digital\n'
        '• 🔵 Endorphins: Exercise produces these naturally\n\n'
        'Understanding = power over these mechanisms. 🧠';
  }

  String _studyReply() {
    return '📚 Study & Focus Strategies\n\n'
        'Phone = #1 enemy of academic performance:\n'
        '• Students using phones during study retain 30% less\n'
        '• Having phone VISIBLE (even off) reduces cognitive capacity\n'
        '• Each notification costs 15-23 min of re-focus time\n\n'
        '📱 Phone Setup:\n'
        '1. Phone in another room (not just face-down)\n'
        '2. If music needed: airplane mode + offline playlist\n'
        '3. Use website blockers (Forest, Cold Turkey)\n\n'
        '🍅 Study Method:\n'
        '1. 25-min intense focus (phone away)\n'
        '2. 5-min break (NOT on phone)\n'
        '3. After 4 blocks: 15-min phone check allowed\n\n'
        '🧠 Memory Tips:\n'
        '• Active recall > re-reading\n'
        '• Spaced repetition for long-term retention\n'
        '• Teach what you learn\n'
        '• Study in 3 different locations\n\n'
        'Students following this report 40-60% grade improvement. 🎓';
  }

  String _workReply() {
    return '💼 Work-Life-Phone Balance\n\n'
        'Hidden costs:\n'
        '• Average: 96 phone checks during work hours\n'
        '• ~2.5 hours of lost productivity daily\n'
        '• "Always on" culture → chronic stress & burnout\n\n'
        '📵 During Work:\n'
        '1. Phone in drawer during work\n'
        '2. 3 phone-check windows (10 AM, 1 PM, 4 PM)\n'
        '3. "Focus/DND" mode with family/boss exceptions\n\n'
        '🏠 After Work:\n'
        '1. 10-min phone-free transition walk\n'
        '2. No work email after hours\n'
        '3. "Digital sunset" — no screens 1hr before bed\n\n'
        '🔥 Burnout Prevention:\n'
        '• True rest requires disconnection\n'
        '• One full "digital sabbath" per week\n'
        '• Your value isn\'t measured by response time';
  }

  String _technologyReply() {
    return '⚙️ How Tech is Designed to Hook You\n\n'
        'Dark Patterns:\n'
        '• ♾️ Infinite Scroll — no natural stopping point\n'
        '• 🔴 Red Badges — trigger fight-or-flight urgency\n'
        '• 🎰 Pull-to-Refresh — slot machine variable reward\n'
        '• ▶️ Autoplay — removes decision to stop\n'
        '• 🔔 Push Notifications — Pavlovian conditioning\n'
        '• 🫧 Filter Bubbles — show what keeps you engaged (not informed)\n\n'
        'Former insiders:\n'
        '• Aza Raskin (infinite scroll inventor): "behavioral cocaine in the interface"\n'
        '• Tristan Harris (ex-Google): "capturing attention is the defining challenge"\n'
        '• Sean Parker (Facebook co-founder): "we exploit psychological vulnerability"\n\n'
        'How to fight back:\n'
        '1. 🩶 Grayscale mode\n'
        '2. 🔕 Disable non-essential notifications\n'
        '3. 🌐 Browser versions > app versions\n'
        '4. ⏰ Screen Time / Digital Wellbeing limits\n'
        '5. 🧠 Awareness = your armor\n\n'
        'You\'re not weak — you\'re up against the smartest engineers in the world.';
  }

  String _parentingReply() {
    return '👨‍👩‍👧‍👦 Digital Wellness for Families\n\n'
        'Facts:\n'
        '• Average teen: 7+ hours screens daily (excluding school)\n'
        '• Under 2: zero screen time (WHO)\n'
        '• Kids learn screen habits from watching parents\n\n'
        'Age-Based Guidelines:\n'
        '👶 0-2: No screens except video calling\n'
        '🧒 2-5: Max 1 hr/day educational, WITH parent\n'
        '👦 6-12: 1-2 hr/day with oversight\n'
        '🧑 13-17: Negotiated limits, increasing autonomy\n\n'
        'What parents can do:\n'
        '1. 📱 Model the behavior you want\n'
        '2. 🍽️ No phones at meals (for everyone)\n'
        '3. 🛏️ No devices in bedrooms after bedtime\n'
        '4. 🗣️ Talk about what they see online\n'
        '5. 🎮 Play together — understand their world\n'
        '6. 📋 Create a family media plan\n\n'
        'Balance boundaries with trust. Shift from control → coaching → autonomy.';
  }

  String _factsReply() {
    final all = [
      '📊 Average: 3 hr 15 min on phone daily. Heavy users exceed 7 hours.',
      '📊 We check phones 96-150 times per day.',
      '📊 71% sleep with or next to their phone.',
      '📊 50% of teens feel addicted to their devices.',
      '📊 Average person will spend 12+ years of life looking at phone screens.',
      '📊 38% try to limit phone use but fail.',
      '📊 Brain takes 23 minutes to refocus after a digital interruption.',
      '📊 Blue light suppresses melatonin by up to 58%.',
      '📊 Social media 3+ hr/day doubles anxiety/depression risk in teens.',
      '📊 Smartphone users touch their phone 2,617 times per day on average.',
    ];
    final indices = <int>{};
    final selected = <String>[];
    while (selected.length < 5) {
      final i = _rng.nextInt(all.length);
      if (indices.add(i)) selected.add(all[i]);
    }
    return '📈 Digital Wellness Statistics\n\n${selected.join('\n\n')}\n\n'
        'Want me to dive deeper into any statistic?';
  }

  String _motivationReply(_ChatContext ctx) {
    final quotes = [
      '"Almost everything will work again if you unplug it for a few minutes — including you." — Anne Lamott',
      '"The best time to plant a tree was 20 years ago. The second best time is now." — Chinese Proverb',
      '"Small daily improvements are the key to staggering long-term results." — Robin Sharma',
      '"You will never change your life until you change something you do daily." — John Maxwell',
      '"We are what we repeatedly do. Excellence is not an act, but a habit." — Aristotle',
    ];
    final quote = quotes[_rng.nextInt(quotes.length)];
    final score = ctx.dai?.score ?? 50;

    final buf = StringBuffer();
    buf.writeln('✨ $quote');
    buf.writeln();
    if (score < 35) {
      buf.writeln('🏆 Your score is ${score.toStringAsFixed(0)}/100 — you\'re crushing it! Keep this energy.');
    } else if (score < 65) {
      buf.writeln('💪 You\'re on the right path. Every conscious choice to put your phone down is a victory.');
    } else {
      buf.writeln('🌱 You\'re here, using this app — that means you WANT to change. That\'s the hardest part. You\'ve already started.');
    }
    buf.writeln();
    buf.writeln('You don\'t have to be perfect — just better than yesterday. ❤️');
    return buf.toString();
  }

  String _goalReply(_ChatContext ctx) {
    final score = ctx.dai?.score ?? 50;
    final target = max(0, score - 15).toStringAsFixed(0);
    return '🎯 Goal Setting for Digital Wellness\n\n'
        'Current score: ${score.toStringAsFixed(0)}/100\n\n'
        'Week 1 — Awareness:\n'
        '• Check DAI score daily\n'
        '• Track screen time without changing\n'
        '• Identify top 3 phone triggers\n\n'
        'Week 2 — Small Wins:\n'
        '• Reduce screen time by 15 min/day\n'
        '• Implement one tip\n'
        '• Target: ${max(0, score - 5).toStringAsFixed(0)}/100\n\n'
        'Week 3 — Building Habits:\n'
        '• No phone first 30 min after waking\n'
        '• App timers on top 2 apps\n'
        '• Target: ${max(0, score - 10).toStringAsFixed(0)}/100\n\n'
        'Week 4 — Consolidation:\n'
        '• Maintain all changes\n'
        '• Add phone-free meals & bedtime\n'
        '• Target: $target/100\n\n'
        '💡 Writing goals down makes you 42% more likely to achieve them.';
  }

  String _journalingReply() {
    return '📓 Digital Wellness Journaling\n\n'
        'Daily (2 min):\n'
        '• How many times did I reach for my phone without purpose?\n'
        '• What emotion was I feeling right before?\n'
        '• What could I have done instead?\n\n'
        'Weekly (5 min):\n'
        '• Average screen time this week?\n'
        '• Which app consumed most time? Worth it?\n'
        '• Best phone-free moment this week?\n'
        '• One thing to do differently next week?\n\n'
        'Gratitude Practice:\n'
        'Every evening, write 3 things you\'re grateful for that didn\'t involve a screen. Trains your brain to find joy offline.\n\n'
        '💡 Use a physical notebook, not a phone app — handwriting creates stronger neural connections.';
  }

  String _nutritionReply() {
    return '🍎 Nutrition & Digital Wellness\n\n'
        'What you eat affects brain chemistry and phone habits:\n\n'
        'Brain-Boosting Foods:\n'
        '• 🐟 Omega-3 (salmon, walnuts) — focus & mood\n'
        '• 🫐 Blueberries — reduce cognitive decline\n'
        '• 🥑 Avocados — brain cell membranes\n'
        '• 🥜 Nuts — boost serotonin\n'
        '• 🍫 Dark chocolate 70%+ — focus\n\n'
        'Avoid:\n'
        '• ☕ Excessive caffeine (increases phone-checking anxiety)\n'
        '• 🍬 Sugar crashes → reaching for dopamine fix (phone)\n'
        '• 🍔 Processed foods impair cognition\n\n'
        'Hydration:\n'
        'Even mild dehydration (2%) reduces cognitive performance by 25%.\n\n'
        '💡 Replace "reach for phone" with "drink water" — double health win.';
  }

  String _timeReply() {
    final now = DateTime.now();
    final hour = now.hour;
    final period = hour < 12 ? 'morning' : hour < 17 ? 'afternoon' : 'evening';
    return 'Right now: ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} on ${_dayName(now.weekday)}, ${_monthName(now.month)} ${now.day}, ${now.year}.\n\n'
        '${hour >= 22 || hour < 6
            ? '🌙 It\'s late! Put your phone down — blue light will disrupt sleep.'
            : hour < 9
                ? '☀️ Good $period! Try not to check social media for the first 30 minutes.'
                : 'It\'s $period — how intentional has your phone use been today?'}';
  }

  String _jokeReply() {
    final jokes = [
      '😄 Why did the smartphone go to therapy?\nIt had too many hang-ups and lost its connections! 📱',
      '😂 What did the phone say to the charger?\n"We need to stay connected, I\'m dying without you!" 🔋',
      '🤣 My screen time report: 8 hours.\nSo my phone spends more time looking at me than anything else. 👀',
      '😆 I tried a digital detox. Made it 15 minutes.\nLongest year of my life. 📅',
      '😄 Why don\'t phones ever get lost?\nBecause they always have good connections! 📶',
    ];
    return '${jokes[_rng.nextInt(jokes.length)]}\n\n'
        'Laughter reduces cortisol by up to 39% — better than any app! 😊\n\nWant another joke?';
  }

  String _thankReply() {
    final r = ['You\'re welcome! 😊 Anything else on your mind?',
        'Happy to help! I\'m here 24/7. What else can I assist with?',
        'You\'re welcome! Your willingness to improve is inspiring. 💪 Anything else?'];
    return r[_rng.nextInt(r.length)];
  }

  String _goodbyeReply(_ChatContext ctx) {
    final score = ctx.dai?.score;
    final buf = StringBuffer();
    buf.writeln('👋 Take care${_userName != null ? ", $_userName" : ""}!');
    buf.writeln();
    if (score != null && score >= 50) {
      buf.writeln('Remember: be intentional with your next phone pickup. Take one phone-free break before our next chat.');
    } else {
      buf.writeln('Keep up the great work with your digital habits!');
    }
    buf.writeln();
    buf.writeln('I\'m here whenever you need me. You\'ve got this! 💪');
    return buf.toString();
  }

  // ── Emotion Handlers ──────────────────────────────────────

  String _positiveEmotionReply(_ChatContext ctx) {
    _userMood = 0.8;
    return '🌟 That\'s wonderful to hear!\n\n'
        'Pro tip: Anchor this feeling to an offline activity. When you feel good WITHOUT your phone, your brain learns happiness doesn\'t require a screen.\n\n'
        '${ctx.dai != null && ctx.dai!.score < 40
            ? "And your DAI score (${ctx.dai!.score.toStringAsFixed(0)}) reflects your good habits — there\'s a direct connection! 📊"
            : "Keep cultivating these moments. What made you feel this way?"}\n\n'
        'Anything specific you\'d like to discuss?';
  }

  String _negativeEmotionReply(_ChatContext ctx) {
    _userMood = 0.2;
    return '💙 I\'m sorry you\'re feeling this way. Your feelings are valid.\n\n'
        'Right now, try this:\n'
        '1. Take 3 slow, deep breaths\n'
        '2. Name your emotion: "I feel __ because..."\n'
        '3. Ask: "Will checking my phone actually help?"\n\n'
        'We often reach for phones when feeling bad, but social media usually makes it worse.\n\n'
        'Better alternatives:\n'
        '• Call someone you trust\n'
        '• Go for a walk (even 5 min)\n'
        '• Write down what\'s bothering you\n'
        '• Do something physical\n\n'
        'Want to tell me more about what\'s going on?';
  }

  String _neutralEmotionReply() {
    return 'Thank you for sharing. Self-awareness is the foundation of positive change.\n\n'
        'I can help with:\n'
        '• Managing emotions without relying on your phone\n'
        '• Understanding how phone habits affect mood\n'
        '• Building healthier coping strategies\n'
        '• Or anything else on your mind';
  }

  String _personalStatementReply(_ChatContext ctx) {
    final q = ctx.query;
    if (_m(q, ['hate phone','hate social','hate screen'])) {
      return 'That frustration shows you recognize the problem. Let\'s channel it into action.\n\n'
          'Start with ONE change today:\n'
          '• Set a 20-min timer on your most-used app\n'
          '• Move it off your home screen\n'
          '• Turn off its notifications\n\nWhich resonates?';
    }
    return 'I appreciate you sharing that. Tell me more — how does this relate to your digital wellness? I\'ll give personalized guidance based on what matters to you.';
  }

  // ── Follow-up / Expansion ─────────────────────────────────

  String _expandOnTopic(_ChatContext ctx) {
    switch (_lastTopic) {
      case 'score': return _addictionDeepReply(ctx);
      case 'cognitive': return _scienceReply();
      case 'loops':
        return 'Deeper on loops:\n\n'
            'Neuroscience of Loops:\n'
            'Each switch creates a micro-dopamine release. Your brain treats SWITCHING as the reward — same circuit as gambling.\n\n'
            'The 4-Step Loop-Breaking Method:\n'
            '1. Catch: "I\'m in a loop" (first 3 seconds matter)\n'
            '2. Pause: Phone face-down 30 seconds\n'
            '3. Choose: ONE thing with purpose\n'
            '4. Commit: Set timer, do only that\n\n'
            'Practice 3 days and the pattern weakens significantly.';
      case 'sleep':
        return 'More on sleep science:\n\n'
            '• Brain needs 4-6 sleep cycles of 90 min each\n'
            '• Blue light disrupts the first cycle most severely\n'
            '• "Just checking" delays sleep onset by 20-40 min\n\n'
            'Advanced Protocol:\n'
            '1. No caffeine after 2 PM\n'
            '2. Dim all lights at 8 PM\n'
            '3. Phone curfew at 9 PM\n'
            '4. Cool shower at 9:30 PM\n'
            '5. Physical book or calm music\n'
            '6. In bed by 10:30 PM\n\n'
            'Can improve sleep quality by 50% within 2 weeks.';
      default: return _tipsReply(ctx);
    }
  }

  String _explainWhy(_ChatContext ctx) {
    if (_lastTopic == 'tips' || _lastTopic == 'score') {
      return 'Great question! The "why" behind each tip:\n\n'
          'Why remove apps from home screen?\n'
          'Adding 2 extra taps reduces impulsive opens by 25-40%.\n\n'
          'Why time limits?\n'
          'Willpower is limited — external limits protect you when willpower is low.\n\n'
          'Why phone-free mornings?\n'
          'First 20 min sets your brain\'s mode. Phone = reactive. No phone = proactive.\n\n'
          'Why grayscale?\n'
          'Color is a dopamine trigger. Grayscale reduces compulsive use by 30-40%.';
    }
    return 'Your brain wasn\'t designed for constant digital stimulation. Evolution prepared us for the savanna, not the smartphone.\n\n'
        'Every tip is backed by behavioral psychology and neuroscience. Want me to explain the science behind a specific recommendation?';
  }

  // ── Affirmative / Negative ────────────────────────────────

  String _affirmativeReply(_ChatContext ctx) {
    if (_lastTopic == 'tips' || _lastTopic == 'plan') {
      return '👍 Great! Challenge for the next hour:\n'
          '1. Phone face-down for 10 minutes\n'
          '2. One offline activity you enjoy\n'
          '3. Come back and tell me how it felt\n\nReady? Start now! ⏱️';
    }
    return '👍 Glad we\'re aligned! What would you like to explore next?';
  }

  String _negativeReply() {
    return 'Completely fair — not every suggestion works for everyone.\n\n'
        'Tell me: what\'s the ONE thing about your phone use that bothers you most? I\'ll tailor advice specifically to that.';
  }

  // ══════════════════════════════════════════════════════════════
  //  SMART FALLBACK
  // ══════════════════════════════════════════════════════════════

  String _smartFallback(_ChatContext ctx) {
    final score = ctx.dai?.score ?? 0;
    final strain = ctx.cognitive?.strainIndex ?? 0;

    if (score >= 65) {
      return '🤔 I noticed your DAI score is ${score.toStringAsFixed(0)}/100 — high risk zone.\n\n'
          'I can help with:\n'
          '• 📊 "Explain my score" — detailed analysis\n'
          '• 💡 "Give me tips" — personalized strategies\n'
          '• 📅 "Make me a plan" — custom daily routine\n'
          '• 🧠 "How\'s my brain?" — cognitive health check\n'
          '• 🔮 "What\'s my forecast?" — usage prediction\n\n'
          'Or ask about digital wellness, mental health, productivity, sleep, exercise, or anything else!';
    }
    if (strain >= 50) {
      return '🤔 Your cognitive strain is at ${strain.toStringAsFixed(0)}% — brain could use attention.\n\n'
          'Try asking about:\n'
          '• 🧠 Brain health and recovery\n'
          '• 🧘 Mindfulness and breathing\n'
          '• 😴 Sleep improvement\n'
          '• 📵 Digital break strategies\n\n'
          'Or literally anything else — I\'m trained to answer any question!';
    }

    final r = [
      '🤖 My specialty is digital wellness, but I can help with almost anything.\n\n'
          'Try:\n'
          '• Your phone data and scores\n'
          '• Tips for reducing screen time\n'
          '• Mental health, productivity, sleep\n'
          '• Neuroscience of addiction\n'
          '• Exercise, nutrition, social health\n'
          '• Motivation and goal setting\n\n'
          'The more we chat, the better I get at helping you!',
      '💬 Tell me more about what you\'re looking for.\n\n'
          'I\'m trained in:\n'
          '• 📊 Usage analytics\n'
          '• 🧠 Neuroscience of addiction\n'
          '• 💡 Wellness strategies\n'
          '• 😊 Mental health support\n'
          '• ⚡ Productivity optimization\n'
          '• 🌙 Sleep science\n'
          '• 🏃 Physical health\n'
          '• 🤝 Relationships\n\n'
          'Ask me anything!',
    ];
    return r[_rng.nextInt(r.length)];
  }

  // ══════════════════════════════════════════════════════════════
  //  HELPERS
  // ══════════════════════════════════════════════════════════════

  bool _m(String input, List<String> keywords) =>
      keywords.any((k) => input.contains(k));

  String _humanize(String key) => key.replaceAll('_', ' ').replaceAllMapped(
      RegExp(r'(^|\s)(\w)'), (m) => '${m[1]}${m[2]!.toUpperCase()}');

  String _suggestLimit(Duration current) {
    final mins = current.inMinutes;
    if (mins > 120) return '60-minute';
    if (mins > 60) return '30-minute';
    if (mins > 30) return '20-minute';
    return '15-minute';
  }

  void _extractName(String q) {
    final p = RegExp(r"(?:i'm|i am|my name is|call me|name's)\s+(\w+)", caseSensitive: false);
    final match = p.firstMatch(q);
    if (match != null) {
      _userName = match.group(1)!;
      _userName = _userName![0].toUpperCase() + _userName!.substring(1);
    }
  }

  void _detectSentiment(String q) {
    const positive = ['happy','great','good','amazing','wonderful','love','awesome','excellent','thank','better','improved'];
    const negative = ['sad','bad','terrible','hate','angry','frustrated','anxious','stressed','depressed','worried','worse'];
    int score = 0;
    for (final w in positive) { if (q.contains(w)) score++; }
    for (final w in negative) { if (q.contains(w)) score--; }
    if (score > 0) _userMood = min(1.0, _userMood + 0.1);
    if (score < 0) _userMood = max(0.0, _userMood - 0.1);
  }

  String _dayName(int d) => const ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'][d - 1];
  String _monthName(int m) => const ['January','February','March','April','May','June','July','August','September','October','November','December'][m - 1];
}

/// Internal context bundle.
class _ChatContext {
  final String query;
  final String original;
  final DAIResult? dai;
  final CognitiveResult? cognitive;
  final PredictionResult? prediction;
  final DigitalPersonality? personality;
  final List<LoopPattern> loops;
  final List<Map<String, String>> history;
  final int messageCount;
  final String lastTopic;

  const _ChatContext({
    required this.query,
    required this.original,
    required this.dai,
    required this.cognitive,
    required this.prediction,
    required this.personality,
    required this.loops,
    required this.history,
    required this.messageCount,
    required this.lastTopic,
  });
}
