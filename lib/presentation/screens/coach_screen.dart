import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/models/forecast_result.dart';
import '../../data/services/ai_chat_service.dart';
import '../../data/services/coach_chat_service.dart';
import '../providers/dashboard_provider.dart';

/// Conversational AI Coach screen with contextual guidance and interactive chatbot.
class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key});

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> with TickerProviderStateMixin {
  final CoachChatService _chatService = CoachChatService();
  final AIChatService _aiService = AIChatService();
  final List<ChatMessage> _messages = [];
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  bool _isBotTyping = false;
  bool _showQuickActions = true;

  /// Whether the AI model is available (API key provided).
  bool get _useAI => _aiService.isAvailable;

  @override
  void initState() {
    super.initState();
    // Send initial greeting after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) => _sendInitialGreeting());
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _sendInitialGreeting() {
    final p = context.read<DashboardProvider>();

    if (_useAI) {
      // AI-powered greeting
      setState(() => _isBotTyping = true);
      _aiService
          .generateReply(
        query: 'Greet me warmly and briefly summarise my current digital '
            'wellness status. Include my DAI score if available.',
        dai: p.daiResult,
        cognitive: p.cognitiveResult,
        prediction: p.predictionResult?.toPredictionResult(),
        personality: p.personality,
        loops: p.loops,
      )
          .then((reply) {
        if (!mounted) return;
        setState(() {
          _isBotTyping = false;
          _messages.add(ChatMessage(text: reply, isUser: false));
        });
        _scrollToBottom();
      });
    } else {
      // Fallback: keyword-based greeting + score
      final greeting = _chatService.generateReply(
        query: 'hello',
        dai: p.daiResult,
        cognitive: p.cognitiveResult,
        prediction: p.predictionResult?.toPredictionResult(),
        personality: p.personality,
        loops: p.loops,
      );
      setState(() {
        _messages.add(ChatMessage(text: greeting, isUser: false));
      });

      if (p.daiResult != null) {
        Future.delayed(const Duration(milliseconds: 800), () {
          if (!mounted) return;
          final scoreMsg = _chatService.generateReply(
            query: 'score',
            dai: p.daiResult,
            cognitive: p.cognitiveResult,
            prediction: p.predictionResult?.toPredictionResult(),
            personality: p.personality,
            loops: p.loops,
          );
          setState(() {
            _messages.add(ChatMessage(text: scoreMsg, isUser: false));
          });
          _scrollToBottom();
        });
      }
    }
  }

  void _handleSubmit(String text) {
    if (text.trim().isEmpty) return;

    _textController.clear();
    setState(() {
      _messages.add(ChatMessage(text: text, isUser: true));
      _isBotTyping = true;
      _showQuickActions = false;
    });
    _scrollToBottom();

    final p = context.read<DashboardProvider>();

    if (_useAI) {
      // AI-powered reply
      _aiService
          .generateReply(
        query: text,
        dai: p.daiResult,
        cognitive: p.cognitiveResult,
        prediction: p.predictionResult?.toPredictionResult(),
        personality: p.personality,
        loops: p.loops,
      )
          .then((reply) {
        if (!mounted) return;
        setState(() {
          _isBotTyping = false;
          _messages.add(ChatMessage(text: reply, isUser: false));
        });
        _scrollToBottom();
      });
    } else {
      // Fallback: keyword-based reply with brief delay
      Future.delayed(const Duration(milliseconds: 600), () {
        if (!mounted) return;
        final reply = _chatService.generateReply(
          query: text,
          dai: p.daiResult,
          cognitive: p.cognitiveResult,
          prediction: p.predictionResult?.toPredictionResult(),
          personality: p.personality,
          loops: p.loops,
        );
        setState(() {
          _isBotTyping = false;
          _messages.add(ChatMessage(text: reply, isUser: false));
        });
        _scrollToBottom();
      });
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 100,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (context, p, _) {
        return SafeArea(
          child: Column(
            children: [
              // ── Header ──────────────────────────────────────
              _buildHeader(context),

              // ── Chat Messages ───────────────────────────────
              Expanded(child: _buildChatList(context)),

              // ── Quick Action Chips ──────────────────────────
              if (_showQuickActions) _buildQuickActions(context),

              // ── Typing Indicator ────────────────────────────
              if (_isBotTyping) _buildTypingIndicator(),

              // ── Input Bar ───────────────────────────────────
              _buildInputBar(context),
            ],
          ),
        );
      },
    );
  }

  // ── Header ────────────────────────────────────────────────────

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: DAITheme.surface,
        border: Border(
          bottom: BorderSide(
            color: DAITheme.primary.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  DAITheme.primary,
                  DAITheme.primary.withValues(alpha: 0.6),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Text('🤖', style: TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('AI Wellness Coach',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: DAITheme.textPrimary,
                        fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: DAITheme.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(_useAI
                            ? 'Online • AI Coach'
                            : 'Online • Analysing your data',
                        style: const TextStyle(
                            color: DAITheme.textSecondary, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded,
                color: DAITheme.textSecondary),
            tooltip: 'Reset chat',
            onPressed: () {
              _aiService.resetChat();
              setState(() {
                _messages.clear();
                _showQuickActions = true;
              });
              _sendInitialGreeting();
            },
          ),
        ],
      ),
    );
  }

  // ── Chat List ─────────────────────────────────────────────────

  Widget _buildChatList(BuildContext context) {
    if (_messages.isEmpty) {
      return const Center(
        child: Text('Starting conversation...',
            style: TextStyle(color: DAITheme.textSecondary)),
      );
    }
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: _messages.length,
      itemBuilder: (ctx, i) => _buildBubble(ctx, _messages[i]),
    );
  }

  Widget _buildBubble(BuildContext ctx, ChatMessage msg) {
    final isUser = msg.isUser;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: DAITheme.primary.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Text('🤖', style: TextStyle(fontSize: 16)),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(ctx).size.width * 0.78,
              ),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isUser
                    ? DAITheme.primary.withValues(alpha: 0.2)
                    : DAITheme.cardColor,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(isUser ? 16 : 4),
                  topRight: Radius.circular(isUser ? 4 : 16),
                  bottomLeft: const Radius.circular(16),
                  bottomRight: const Radius.circular(16),
                ),
                border: isUser
                    ? Border.all(
                        color: DAITheme.primary.withValues(alpha: 0.3),
                        width: 1)
                    : null,
              ),
              child: Text(msg.text,
                  style: const TextStyle(
                      color: DAITheme.textPrimary,
                      fontSize: 14,
                      height: 1.5)),
            ),
          ),
          if (isUser) const SizedBox(width: 8),
        ],
      ),
    );
  }

  // ── Quick Action Chips ────────────────────────────────────────

  Widget _buildQuickActions(BuildContext context) {
    const chips = [
      _QuickChip('📊 My Score', 'How is my score?'),
      _QuickChip('💡 Tips', 'Give me tips to reduce addiction'),
      _QuickChip('🧠 Brain Health', 'How is my brain health?'),
      _QuickChip('📱 Top Apps', 'Which apps should I limit?'),
      _QuickChip('🔮 Forecast', 'What\'s my prediction?'),
      _QuickChip('📅 Daily Plan', 'Make me a daily plan'),
      _QuickChip('🌙 Sleep Tips', 'Help me with sleep hygiene'),
      _QuickChip('🧘 Take a Break', 'I need a digital break'),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      height: 52,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        scrollDirection: Axis.horizontal,
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (ctx, i) => ActionChip(
          label: Text(chips[i].label,
              style: const TextStyle(
                  color: DAITheme.textPrimary, fontSize: 12)),
          backgroundColor: DAITheme.cardColor,
          side: BorderSide(
              color: DAITheme.primary.withValues(alpha: 0.3)),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          onPressed: () => _handleSubmit(chips[i].query),
        ),
      ),
    );
  }

  // ── Typing Indicator ──────────────────────────────────────────

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 8),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: DAITheme.primary.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Text('🤖', style: TextStyle(fontSize: 16)),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: DAITheme.cardColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const _TypingDots(),
          ),
        ],
      ),
    );
  }

  // ── Input Bar ─────────────────────────────────────────────────

  Widget _buildInputBar(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          12, 8, 8, MediaQuery.of(context).padding.bottom + 8),
      decoration: BoxDecoration(
        color: DAITheme.surface,
        border: Border(
          top: BorderSide(
            color: DAITheme.primary.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: DAITheme.cardColor,
                borderRadius: BorderRadius.circular(24),
              ),
              child: TextField(
                controller: _textController,
                focusNode: _focusNode,
                style: const TextStyle(
                    color: DAITheme.textPrimary, fontSize: 14),
                decoration: const InputDecoration(
                  hintText: 'Ask about your usage habits...',
                  hintStyle: TextStyle(
                      color: DAITheme.textSecondary, fontSize: 14),
                  border: InputBorder.none,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                textInputAction: TextInputAction.send,
                onSubmitted: _handleSubmit,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [DAITheme.primary, Color(0xFF8B7FFF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.send_rounded,
                  color: Colors.white, size: 20),
              onPressed: () => _handleSubmit(_textController.text),
            ),
          ),
        ],
      ),
    );
  }
}

/// Quick action chip data.
class _QuickChip {
  final String label;
  final String query;
  const _QuickChip(this.label, this.query);
}

/// Animated typing dots indicator.
class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with TickerProviderStateMixin {
  late final List<AnimationController> _controllers;
  late final List<Animation<double>> _animations;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
        3,
        (i) => AnimationController(
              vsync: this,
              duration: const Duration(milliseconds: 400),
            ));
    _animations = _controllers.map((c) {
      return Tween<double>(begin: 0, end: -6).animate(
        CurvedAnimation(parent: c, curve: Curves.easeInOut),
      );
    }).toList();

    // Stagger the dot animations
    for (var i = 0; i < 3; i++) {
      Future.delayed(Duration(milliseconds: i * 150), () {
        if (mounted) _controllers[i].repeat(reverse: true);
      });
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        return AnimatedBuilder(
          animation: _animations[i],
          builder: (_, child) => Transform.translate(
            offset: Offset(0, _animations[i].value),
            child: child,
          ),
          child: Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: DAITheme.textSecondary.withValues(alpha: 0.6),
              shape: BoxShape.circle,
            ),
          ),
        );
      }),
    );
  }
}
