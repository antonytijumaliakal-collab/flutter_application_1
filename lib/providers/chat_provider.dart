import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/message.dart';
import '../services/ai_chat_service.dart';
import '../models/daily_log.dart';
import '../models/user_session.dart';
import '../services/log_service.dart';
import '../services/safety_filter_service.dart';
import '../services/sentiment_service.dart';
import '../utils/notification_service.dart';

/// State for the chat feature, includes messages, typing indicator and user info.
class ChatState {
  final List<ChatMessage> messages;
  final bool isTyping;
  final UserSession userSession;

  ChatState({
    this.messages = const [],
    this.isTyping = false,
    UserSession? userSession,
  }) : userSession = userSession ?? UserSession();

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isTyping,
    UserSession? userSession,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      isTyping: isTyping ?? this.isTyping,
      userSession: userSession ?? this.userSession,
    );
  }
}

/// Manages chat messages, AI typing delay, and user tracking.
class ChatNotifier extends StateNotifier<ChatState> {
  ChatNotifier(
    this._aiService,
    this._logService,
    this._notificationService,
    this._safetyFilter,
    this._sentimentService,
  ) : super(ChatState());

  final AiChatService _aiService;
  final LogService _logService;
  final NotificationService _notificationService;
  final SafetyFilterService _safetyFilter;
  final SentimentService _sentimentService;

  /// Sends a user message and triggers AI response with delay.
  Future<void> sendUserMessage(String text) async {
    // look for reminder requests
    if (_looksLikeReminder(text)) {
      await _notificationService.scheduleDailyCheckIn();
      final note = ChatMessage(
        text:
            'Okay, I set a notification to remind you about that walk. Hope it helps!',
        sender: Sender.ai,
      );
      state = state.copyWith(messages: [...state.messages, note]);
      return;
    }
    if (text.trim().isEmpty) return;

    // Pipeline stage 1: safety gate remains first so crisis handling is immediate.
    final safety = _safetyFilter.check(text);
    final userMsg = ChatMessage(text: text, sender: Sender.user);
    if (safety.isCrisis) {
      final crisisReply = ChatMessage(
        text:
            safety.response ??
            'I\'m really glad you reached out. Please contact local emergency services or a trusted person right now.',
        sender: Sender.ai,
      );
      state = state.copyWith(
        messages: [...state.messages, userMsg, crisisReply],
      );
      return;
    }

    // Pipeline stage 2: VADER-style sentiment runs before mood detection.
    final sentiment = _sentimentService.analyze(text);
    // Pipeline stage 3: mood/craving extraction receives sentiment compound.
    final log = _extractLogFromText(text, sentiment.compound);

    // update state immediately
    state = state.copyWith(
      messages: [...state.messages, userMsg],
      // Store compound in session memory for context-aware future replies.
      userSession: state.userSession.addMessage(text, log, sentiment.compound),
    );

    // optionally persist log
    await _logService.saveLog(log);

    // simulate typing (short, non-disruptive delay)
    state = state.copyWith(isTyping: true);
    await Future.delayed(const Duration(milliseconds: 800));

    // Pipeline stage 4: deterministic response composer consumes all prior
    // stage outputs (sentiment, mood/craving signals, and session memory).
    final aiText = await _aiService.generateResponse(
      text,
      state.userSession,
      sentiment,
      moodScore: log.mood,
      cravingIntensity: log.cravings,
      triggers: log.triggers,
      timestamp: DateTime.now(),
    );

    // avoid repeating the exact same AI message back-to-back
    final lastAi = state.messages.lastWhere(
      (m) => m.sender == Sender.ai,
      orElse: () => ChatMessage(text: '', sender: Sender.ai),
    );

    var finalAiText = aiText;
    if (lastAi.text.isNotEmpty && lastAi.text.trim() == aiText.trim()) {
      const alternatives = [
        'I hear you. What is the next small step you can take now?',
        'Thanks for sharing. What support would help most right now?',
        'You are not alone in this. Do you want a 1-minute grounding step?',
      ];
      finalAiText = _deterministicPick(alternatives, text);
    }

    final aiMsg = ChatMessage(text: finalAiText, sender: Sender.ai);

    state = state.copyWith(
      isTyping: false,
      messages: [...state.messages, aiMsg],
    );
  }

  bool _looksLikeReminder(String text) {
    final lower = text.toLowerCase();
    return lower.contains('remind') ||
        lower.contains('notification') ||
        lower.contains('reminder');
  }

  String _deterministicPick(List<String> options, String seed) {
    var hash = 17;
    for (final code in seed.codeUnits) {
      hash = 37 * hash + code;
      hash &= 0x7fffffff;
    }
    return options[hash % options.length];
  }

  DailyLog _extractLogFromText(String text, double sentimentCompound) {
    int mood = 3;
    int cravings = 0;
    final triggers = <String>[];

    final lower = text.toLowerCase();
    if (lower.contains('sad')) triggers.add('sad');
    if (lower.contains('happy')) triggers.add('happy');
    if (lower.contains('angry')) triggers.add('angry');

    final moodMatch = RegExp(r'mood\s*(\d)').firstMatch(lower);
    if (moodMatch != null) mood = int.parse(moodMatch.group(1)!);

    // Sentiment-informed mood adjustment: negative lowers mood, positive lifts.
    if (moodMatch == null) {
      if (sentimentCompound >= 0.5) {
        mood = 4;
      } else if (sentimentCompound <= -0.5) {
        mood = 2;
      }
    }

    final cravingMatch = RegExp(r'crav(?:ing)?\s*(\d)').firstMatch(lower);
    if (cravingMatch != null) {
      cravings = int.parse(cravingMatch.group(1)!);
    } else {
      // Infer craving only when urge/alcohol language is present.
      cravings = _inferCravingIntensity(lower);
    }

    return DailyLog(mood: mood, cravings: cravings, triggers: triggers);
  }

  int _inferCravingIntensity(String lower) {
    if (RegExp(
      r"\b(relapse|i need a drink|cant stop|can't stop)\b",
    ).hasMatch(lower)) {
      return 5;
    }
    if (RegExp(r'\b(craving|crave|urge|drink|alcohol)\b').hasMatch(lower)) {
      return 4;
    }
    if (RegExp(r'\b(trigger|bar|party)\b').hasMatch(lower)) {
      return 2;
    }
    return 0;
  }
}

final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  return ChatNotifier(
    AiChatService(),
    LogService(),
    NotificationService(),
    SafetyFilterService(),
    SentimentService(),
  );
});
